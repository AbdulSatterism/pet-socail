import { z } from 'zod';
import { realtime } from '@/realtime/emitter';
import { userRoom } from '@/realtime/events';
import { whoIsOnline } from '@/realtime/presence';
import { logger } from '@/shared/logger';
import {
  type Conversation,
  type ConversationMember,
  type MessageType,
  Prisma,
  prisma,
  type Profile,
} from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  likeText,
} from '@/util/paging';
import { getSetting } from '@/util/settings';
import AppError from '../../errors/AppError';
import type { Actor } from '../../middlewares/actAs';
import { useLimit } from '../../middlewares/rateLimit';
import { MediaService } from '../media/media.service';
import { queuePush } from '../notifications/push';
import { PostsService } from '../posts/posts.service';
import {
  toSummaries,
  withOwnerName,
  type WithOwner,
} from '../profiles/publicProfile';
import { visibilityFilter } from '../profiles/visibility';
import { friendKey, SocialService } from '../social/social.service';
import { StoriesService } from '../stories/stories.service';
import { type ChatMessage, toMessages } from './chatShape';

const DAY = 24 * 3600;
/** Muted without an end. */
const FOREVER = new Date('9999-01-01');

export type NewMessage = {
  /** The other profile. The conversation starts with the first message. */
  to: string;
  clientId: string;
  type: Extract<MessageType, 'TEXT' | 'IMAGE' | 'POST' | 'STORY_REPLY'>;
  body?: string;
  mediaId?: string;
  refId?: string;
};

export const directKey = (a: string, b: string) =>
  a < b ? `${a}:${b}` : `${b}:${a}`;

type Policy = 'OK' | 'FRIENDS_ONLY' | 'NOBODY';
const policyOf = (target: Profile, friends: boolean): Policy =>
  target.messagePolicy === 'NOBODY'
    ? 'NOBODY'
    : target.messagePolicy === 'FRIENDS' && !friends
      ? 'FRIENDS_ONLY'
      : 'OK';
const refused = () =>
  new AppError(403, 'You cannot write to this profile', 'CANNOT_MESSAGE');

const areFriends = async (db: Prisma.TransactionClient, a: string, b: string) =>
  (await db.friendship.count({ where: friendKey(a, b) })) > 0;

const known = (senderId: string, clientId: string) =>
  prisma.message.findUnique({
    where: { senderId_clientId: { senderId, clientId } },
    include: { media: true },
  });

/** The shared post or answered story must be visible to the one who sends it. */
const checkCard = async (actor: Actor, { type, refId, to }: NewMessage) => {
  if (type === 'POST') await PostsService.visible(actor, refId!);
  if (type === 'STORY_REPLY') {
    const story = await StoriesService.visible(actor, refId!);
    if (story.authorId !== to) throw new AppError(404, 'Story not found');
  }
};

const preview = ({ type, body }: ChatMessage) =>
  type === 'IMAGE'
    ? 'Sent a photo'
    : type === 'POST'
      ? 'Shared a post'
      : (body ?? '').slice(0, 120);

/** Sends once per `clientId`, however often the phone tries. */
const send = async (actor: Actor, input: NewMessage): Promise<ChatMessage> => {
  const me = actor.profile.id;
  const before = await known(me, input.clientId);
  if (before) return (await toMessages(actor, [before]))[0]!;

  const { userId } = actor;
  await useLimit('message', userId, await getSetting('chat.maxPerMinute'), 60);
  await checkCard(actor, input);
  const key = directKey(me, input.to);
  if (!(await prisma.conversation.count({ where: { directKey: key } }))) {
    if (!(await areFriends(prisma, me, input.to))) {
      await useLimit(
        'message-new',
        userId,
        await getSetting('chat.maxNewPerDay'),
        DAY,
      );
    }
  }

  let sent;
  try {
    sent = await prisma.$transaction(async tx => {
      // The same locks as a block, so nothing slips in beside one.
      await SocialService.lock(tx, [me, input.to]);
      const target = await tx.profile.findFirst({
        where: { AND: [{ id: input.to }, visibilityFilter(userId)] },
      });
      // A block looks like any other refusal.
      if (!target) throw refused();
      if (target.ownerId === userId) {
        throw new AppError(400, 'This is your own profile', 'OWN_PROFILE');
      }
      const friends = await areFriends(tx, me, target.id);
      if (policyOf(target, friends) !== 'OK') throw refused();

      let conversation = await tx.conversation.findUnique({
        where: { directKey: key },
      });
      conversation ??= await tx.conversation.create({
        data: {
          directKey: key,
          startedById: me,
          isRequest: !friends,
          members: { create: [{ profileId: me }, { profileId: target.id }] },
        },
      });
      // An answer accepts the request; becoming friends does too.
      const isRequest =
        conversation.isRequest && conversation.startedById === me && !friends;
      if (isRequest) {
        const written = await tx.message.count({
          where: { conversationId: conversation.id },
        });
        if (written >= (await getSetting('chat.maxInRequest'))) {
          throw new AppError(
            403,
            'Wait for an answer first',
            'REQUEST_PENDING',
          );
        }
      }
      // Always later than the last one, so the order is the same on every phone.
      const last = conversation.lastMessageAt?.getTime() ?? 0;
      const createdAt = new Date(Math.max(Date.now(), last + 1));
      const { id } = await tx.message.create({
        data: {
          conversationId: conversation.id,
          senderId: me,
          clientId: input.clientId,
          type: input.type,
          body: input.body,
          refId: input.refId,
          createdAt,
        },
      });
      if (input.mediaId)
        await MediaService.attach(tx, userId, [input.mediaId], {
          messageId: id,
        });
      await tx.conversation.update({
        where: { id: conversation.id },
        data: { lastMessageAt: createdAt, isRequest },
      });
      const member = (profileId: string) => ({
        conversationId_profileId: {
          conversationId: conversation.id,
          profileId,
        },
      });
      await tx.conversationMember.update({
        where: member(me),
        data: { isCleared: false, unreadCount: 0, lastReadAt: createdAt },
      });
      const other = await tx.conversationMember.update({
        where: member(target.id),
        data: { isCleared: false, unreadCount: { increment: 1 } },
      });
      const message = await tx.message.findUniqueOrThrow({
        where: { id },
        include: { media: true },
      });
      return { message, target, other };
    });
  } catch (err) {
    // The same message arrived twice at one moment; the other one was saved.
    const twice =
      err instanceof Prisma.PrismaClientKnownRequestError &&
      err.code === 'P2002';
    const saved = twice && (await known(me, input.clientId));
    if (!saved) throw err;
    return (await toMessages(actor, [saved]))[0]!;
  }

  const { message, target, other } = sent;
  const [mine] = await toMessages(actor, [message]);
  const reader = { userId: target.ownerId, profile: target };
  const [theirs] = await toMessages(reader, [message]);
  // The own other phones need it as well.
  realtime()
    .to(userRoom(userId))
    .emit('message:new', { profileId: me, message: mine! });
  const muted = other.mutedUntil && other.mutedUntil > new Date();
  const news = { title: actor.profile.name, body: preview(theirs!) };
  realtime()
    .to(userRoom(target.ownerId))
    .emit('message:new', {
      profileId: target.id,
      message: theirs!,
      ...(!muted && { banner: news }),
    });
  realtime().to(userRoom(target.ownerId)).emit('counters');
  if (!muted) {
    await queuePush({
      userId: target.ownerId,
      category: 'MESSAGES',
      ...news,
      data: {
        type: 'MESSAGE',
        profileId: target.id,
        entityType: 'CHAT',
        entityId: me,
      },
    }).catch(err => logger.error({ err }, 'push was not queued'));
  }
  return mine!;
};

type Member = ConversationMember & { profile: WithOwner };
type Chat = Conversation & { members: Member[] };
const withMembers = {
  members: { include: { profile: withOwnerName } },
} as const;

/** Chats of the acting profile whose other side may be seen. */
const mine = (actor: Actor): Prisma.ConversationWhereInput => ({
  AND: [
    { members: { some: { profileId: actor.profile.id } } },
    {
      members: {
        some: {
          profileId: { not: actor.profile.id },
          profile: visibilityFilter(actor.userId),
        },
      },
    },
  ],
});

const sidesOf = (actor: Actor, chat: Chat) => ({
  me: chat.members.find(m => m.profileId === actor.profile.id)!,
  other: chat.members.find(m => m.profileId !== actor.profile.id)!,
});

/** What this side still sees of a chat. */
const seenBy = (me: ConversationMember): Prisma.MessageWhereInput => ({
  conversationId: me.conversationId,
  NOT: { hiddenFor: { has: me.profileId } },
  ...(me.clearedAt && { createdAt: { gt: me.clearedAt } }),
});

const toChats = async (actor: Actor, chats: Chat[]) => {
  if (!chats.length) return [];
  const sides = chats.map(c => sidesOf(actor, c));
  const [summaries, online, lasts] = await Promise.all([
    toSummaries(
      actor,
      sides.map(s => s.other.profile),
    ),
    whoIsOnline([...new Set(sides.map(s => s.other.profile.ownerId))]),
    Promise.all(
      sides.map(s =>
        prisma.message.findFirst({
          where: seenBy(s.me),
          include: { media: true },
          orderBy: { createdAt: 'desc' },
        }),
      ),
    ),
  ]);
  const messages = await toMessages(
    actor,
    lasts.flatMap(m => m ?? []),
  );
  return chats.map((chat, i) => {
    const { me, other } = sides[i]!;
    const startedByMe = chat.startedById === me.profileId;
    // A stranger learns neither who is online nor what was read before the answer.
    const open = !(chat.isRequest && startedByMe);
    return {
      id: chat.id,
      other: summaries[i]!,
      lastMessage: messages.find(m => m.id === lasts[i]?.id) ?? null,
      unreadCount: me.unreadCount,
      /** Waits for this side to accept. */
      isRequest: chat.isRequest && !startedByMe,
      /** Waits for the other side. */
      isWaiting: chat.isRequest && startedByMe,
      muted: Boolean(me.mutedUntil && me.mutedUntil > new Date()),
      online: open && online.has(other.profile.ownerId),
      otherReadAt: open ? (other.lastReadAt?.toISOString() ?? null) : null,
      lastMessageAt: (chat.lastMessageAt ?? chat.createdAt).toISOString(),
    };
  });
};

const chatCursor = z.tuple([z.iso.datetime(), z.uuid()]);

const list = async (
  actor: Actor,
  {
    kind,
    q,
    cursor,
    limit,
  }: CursorQuery & { kind: 'inbox' | 'requests'; q?: string },
) => {
  const me = actor.profile.id;
  const after = cursor ? decodeCursor(cursor, chatCursor) : null;
  const waitingForMe = { isRequest: true, startedById: { not: me } };
  const contains =
    q &&
    ({ contains: likeText(q.replace(/^@/, '')), mode: 'insensitive' } as const);
  const rows = await prisma.conversation.findMany({
    where: {
      AND: [
        mine(actor),
        { members: { some: { profileId: me, isCleared: false } } },
        kind === 'requests' ? waitingForMe : { NOT: waitingForMe },
        contains
          ? {
              members: {
                some: {
                  profileId: { not: me },
                  profile: {
                    OR: [
                      { name: contains },
                      { handle: contains },
                      { owner: { fullName: contains } },
                    ],
                  },
                },
              },
            }
          : {},
        after
          ? {
              OR: [
                { lastMessageAt: { lt: after[0] } },
                { lastMessageAt: after[0], id: { lt: after[1] } },
              ],
            }
          : {},
      ],
    },
    include: withMembers,
    orderBy: [{ lastMessageAt: 'desc' }, { id: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, c =>
    encodeCursor([(c.lastMessageAt ?? c.createdAt).toISOString(), c.id]),
  );
  return { items: await toChats(actor, page), meta };
};

const find = async (actor: Actor, id: string) => {
  const chat = await prisma.conversation.findFirst({
    where: { AND: [{ id }, mine(actor)] },
    include: withMembers,
  });
  if (!chat) throw new AppError(404, 'Chat not found');
  return { chat, ...sidesOf(actor, chat) };
};
const get = async (actor: Actor, id: string) =>
  (await toChats(actor, [(await find(actor, id)).chat]))[0]!;

/** For opening a chat from a profile: it may not exist yet. */
const withProfile = async (actor: Actor, otherId: string) => {
  const other = await prisma.profile.findFirst({
    where: { AND: [{ id: otherId }, visibilityFilter(actor.userId)] },
    ...withOwnerName,
  });
  if (!other || other.ownerId === actor.userId)
    throw new AppError(404, 'Profile not found');
  const chat = await prisma.conversation.findFirst({
    where: {
      AND: [{ directKey: directKey(actor.profile.id, other.id) }, mine(actor)],
    },
    include: withMembers,
  });
  const friends = await areFriends(prisma, actor.profile.id, other.id);
  return {
    other: (await toSummaries(actor, [other]))[0]!,
    chat: chat ? (await toChats(actor, [chat]))[0]! : null,
    canWrite: policyOf(other, friends) === 'OK',
  };
};

const messageCursor = z.tuple([z.iso.datetime()]);

/** Newest first; with `after` the ones since then, oldest first, to catch up. */
const messages = async (
  actor: Actor,
  id: string,
  { cursor, limit, after }: CursorQuery & { after?: string },
) => {
  const { me } = await find(actor, id);
  const [from] = cursor ? decodeCursor(cursor, messageCursor) : [];
  // The time is unique within one chat.
  const rows = await prisma.message.findMany({
    where: {
      AND: [
        seenBy(me),
        after
          ? { createdAt: { gt: from ?? after } }
          : { createdAt: { lt: from } },
      ],
    },
    include: { media: true },
    orderBy: { createdAt: after ? 'asc' : 'desc' },
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, m =>
    encodeCursor([m.createdAt.toISOString()]),
  );
  return { items: await toMessages(actor, page), meta };
};

/** Everything up to `at` is read. Later messages stay unread. */
const markRead = async (actor: Actor, id: string, at: Date) => {
  const { chat, me, other } = await find(actor, id);
  const upTo = new Date(Math.min(at.getTime(), Date.now()));
  if (me.lastReadAt && me.lastReadAt >= upTo && !me.unreadCount) return;
  await prisma.$transaction(async tx => {
    // A new message updates the same row, so one of them waits for the other.
    await tx.$queryRaw`SELECT 1 FROM "ConversationMember"
      WHERE "conversationId" = ${id}::uuid AND "profileId" = ${me.profileId}::uuid FOR UPDATE`;
    const unreadCount = await tx.message.count({
      where: {
        ...seenBy(me),
        senderId: other.profileId,
        createdAt: { gt: upTo },
      },
    });
    await tx.conversationMember.update({
      where: {
        conversationId_profileId: {
          conversationId: id,
          profileId: me.profileId,
        },
      },
      data: { unreadCount, lastReadAt: upTo },
    });
  });
  realtime().to(userRoom(actor.userId)).emit('counters');
  if (!chat.isRequest) {
    realtime().to(userRoom(other.profile.ownerId)).emit('message:read', {
      profileId: other.profileId,
      conversationId: id,
      at: upTo.toISOString(),
    });
  }
};

const typing = async (actor: Actor, id: string, on: boolean) => {
  const { chat, other } = await find(actor, id);
  if (chat.isRequest) return;
  realtime()
    .to(userRoom(other.profile.ownerId))
    .emit('typing', { profileId: other.profileId, conversationId: id, on });
};

const accept = async (actor: Actor, id: string) => {
  const { chat } = await find(actor, id);
  if (chat.startedById !== actor.profile.id) {
    await prisma.conversation.update({
      where: { id },
      data: { isRequest: false },
    });
    realtime().to(userRoom(actor.userId)).emit('counters');
  }
  return get(actor, id);
};

/** Deletes the chat for this side only. A new message brings it back without the old ones. */
const clear = async (actor: Actor, id: string) => {
  await find(actor, id);
  await prisma.conversationMember.update({
    where: {
      conversationId_profileId: {
        conversationId: id,
        profileId: actor.profile.id,
      },
    },
    data: { clearedAt: new Date(), isCleared: true, unreadCount: 0 },
  });
  realtime().to(userRoom(actor.userId)).emit('counters');
};

const setMuted = async (actor: Actor, id: string, muted: boolean) => {
  await find(actor, id);
  await prisma.conversationMember.update({
    where: {
      conversationId_profileId: {
        conversationId: id,
        profileId: actor.profile.id,
      },
    },
    data: { mutedUntil: muted ? FOREVER : null },
  });
  return get(actor, id);
};

const visibleMessage = async (actor: Actor, messageId: string) => {
  const message = await prisma.message.findUnique({ where: { id: messageId } });
  if (!message || message.hiddenFor.includes(actor.profile.id)) {
    throw new AppError(404, 'Message not found');
  }
  await find(actor, message.conversationId);
  return message;
};

/** The other side keeps it. */
const hideMessage = async (actor: Actor, messageId: string) => {
  await visibleMessage(actor, messageId);
  await prisma.message.update({
    where: { id: messageId },
    data: { hiddenFor: { push: actor.profile.id } },
  });
};

export const ChatService = {
  accept,
  clear,
  get,
  hideMessage,
  list,
  markRead,
  messages,
  send,
  setMuted,
  typing,
  visibleMessage,
  withProfile,
};
