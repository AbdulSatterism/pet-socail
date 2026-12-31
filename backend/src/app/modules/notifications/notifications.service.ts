import { type DevicePlatform, prisma } from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  timeCursor,
} from '@/util/paging';
import { fileUrl } from '@/util/storage';
import { realtime } from '@/realtime/emitter';
import { userRoom } from '@/realtime/events';
import { visibilityFilter } from '../profiles/visibility';
import { PUSH_CATEGORIES, type PushCategory } from './push';

/** A row stays away while its last actor is blocked or suspended. */
const visibleTo = (userId: string) => ({
  userId,
  OR: [
    { actorId: null, actorIds: { isEmpty: true } },
    { actor: visibilityFilter(userId) },
  ],
});

/** For all pets and pages of the user; `profileId` says which one is meant. */
const list = async (userId: string, { cursor, limit }: CursorQuery) => {
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.notification.findMany({
    where: {
      AND: [
        visibleTo(userId),
        after
          ? {
              OR: [
                { createdAt: { lt: after[0] } },
                { createdAt: after[0], id: { lt: after[1] } },
              ],
            }
          : {},
      ],
    },
    include: { actor: true },
    orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, n =>
    encodeCursor([n.createdAt.toISOString(), n.id]),
  );
  return {
    items: page.map(n => ({
      id: n.id,
      type: n.type,
      profileId: n.profileId,
      actor: n.actor && {
        id: n.actor.id,
        name: n.actor.name,
        avatarUrl: fileUrl(n.actor.avatarKey),
      },
      othersCount: Math.max(n.actorIds.length - 1, 0),
      entityType: n.entityType,
      entityId: n.entityId,
      title: n.title,
      body: n.body,
      read: Boolean(n.readAt),
      createdAt: n.createdAt.toISOString(),
    })),
    meta,
  };
};

/** Marks one, or everything up to a moment, so news that arrives meanwhile stays unread. */
const markRead = async (
  userId: string,
  { id, before }: { id?: string; before?: string },
) => {
  await prisma.notification.updateMany({
    where: {
      userId,
      readAt: null,
      ...(id ? { id } : { createdAt: { lte: before } }),
    },
    data: { readAt: new Date() },
  });
  realtime().to(userRoom(userId)).emit('counters');
};

/** Numbers for the badges: per own profile, and notifications for all together. */
const counters = async (userId: string) => {
  const [profiles, notifications] = await Promise.all([
    prisma.profile.findMany({
      where: { ownerId: userId, deletedAt: null },
      select: { id: true },
      orderBy: { createdAt: 'asc' },
    }),
    prisma.notification.count({
      where: { AND: [visibleTo(userId), { readAt: null }] },
    }),
  ]);
  const unread = await prisma.conversationMember.findMany({
    where: {
      profileId: { in: profiles.map(p => p.id) },
      unreadCount: { gt: 0 },
      isCleared: false,
      conversation: {
        members: {
          some: {
            profile: visibilityFilter(userId),
            NOT: { profile: { ownerId: userId } },
          },
        },
      },
    },
    include: {
      conversation: { select: { isRequest: true, startedById: true } },
    },
  });
  return {
    notifications,
    profiles: profiles.map(({ id }) => {
      const mine = unread.filter(m => m.profileId === id);
      const requests = mine.filter(
        m => m.conversation.isRequest && m.conversation.startedById !== id,
      ).length;
      return { profileId: id, chats: mine.length - requests, requests };
    }),
  };
};

/** A phone belongs to the user who logged in last. */
const addDevice = async (
  userId: string,
  token: string,
  platform: DevicePlatform,
) => {
  await prisma.deviceToken.upsert({
    where: { token },
    create: { userId, token, platform },
    update: { userId, platform },
  });
};
const removeDevice = async (userId: string, token: string) => {
  await prisma.deviceToken.deleteMany({ where: { userId, token } });
};

const pushSettings = async (userId: string) => {
  const { mutedPush } = await prisma.user.findUniqueOrThrow({
    where: { id: userId },
  });
  return Object.fromEntries(
    PUSH_CATEGORIES.map(c => [c, !mutedPush.includes(c)]),
  ) as Record<PushCategory, boolean>;
};
const setPushSettings = async (
  userId: string,
  changes: Partial<Record<PushCategory, boolean>>,
) => {
  const wanted = { ...(await pushSettings(userId)), ...changes };
  await prisma.user.update({
    where: { id: userId },
    data: { mutedPush: PUSH_CATEGORIES.filter(c => !wanted[c]) },
  });
  return pushSettings(userId);
};

export const NotificationsService = {
  addDevice,
  counters,
  list,
  markRead,
  pushSettings,
  removeDevice,
  setPushSettings,
};
