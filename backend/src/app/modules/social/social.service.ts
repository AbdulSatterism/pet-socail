import { z } from 'zod';
import { type Prisma, prisma, type Profile } from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  timeCursor,
} from '@/util/paging';
import { getSetting } from '@/util/settings';
import AppError from '../../errors/AppError';
import type { Actor } from '../../middlewares/actAs';
import { useLimit } from '../../middlewares/rateLimit';
import { notify, withdraw } from '../notifications/notify';
import {
  toSummaries,
  withOwnerName,
  type WithOwner,
} from '../profiles/publicProfile';
import { visibilityFilter } from '../profiles/visibility';
import { recount } from './counters';

type Tx = Prisma.TransactionClient;
const DAY = 24 * 3600;

/** Friendships are stored once, with the smaller id first. */
export const friendKey = (a: string, b: string) =>
  a < b ? { profileAId: a, profileBId: b } : { profileAId: b, profileBId: a };

const lock = (tx: Tx, ids: string[]) =>
  tx.$queryRaw`SELECT id FROM "Profile" WHERE id = ANY(${ids}::uuid[]) ORDER BY id FOR UPDATE`;

/**
 * Runs a change between two profiles. Both rows are locked in a fixed order, so counters
 * stay right and a block at the same moment cannot be missed.
 */
const withTarget = <T>(
  actor: Actor,
  targetId: string,
  change: (tx: Tx, target: Profile) => Promise<T>,
) =>
  prisma.$transaction(async tx => {
    await lock(tx, [actor.profile.id, targetId]);
    const target = await tx.profile.findFirst({
      where: { AND: [{ id: targetId }, visibilityFilter(actor.userId)] },
    });
    if (!target) throw new AppError(404, 'Profile not found');
    if (target.ownerId === actor.userId) {
      throw new AppError(400, 'This is your own profile', 'OWN_PROFILE');
    }
    return change(tx, target);
  });

const addCounts = async (
  tx: Tx,
  followerId: string,
  followingId: string,
  by: 1 | -1,
) => {
  await tx.profile.update({
    where: { id: followerId },
    data: { followingCount: { increment: by } },
  });
  await tx.profile.update({
    where: { id: followingId },
    data: { followerCount: { increment: by } },
  });
};

/** Makes sure an approved follow exists. Safe to repeat. */
const approveFollow = async (
  tx: Tx,
  followerId: string,
  followingId: string,
) => {
  const key = { followerId_followingId: { followerId, followingId } };
  const existing = await tx.follow.findUnique({ where: key });
  if (existing?.approvedAt) return false;
  await tx.follow.upsert({
    where: key,
    create: { followerId, followingId, approvedAt: new Date() },
    update: { approvedAt: new Date() },
  });
  await addCounts(tx, followerId, followingId, 1);
  return true;
};

const follow = async (actor: Actor, targetId: string) => {
  await useLimit(
    'follow',
    actor.userId,
    await getSetting('follow.maxPerDay'),
    DAY,
  );
  const me = actor.profile.id;
  const news = await withTarget(actor, targetId, async (tx, target) => {
    if (!target.isPrivate) {
      return (await approveFollow(tx, me, target.id)) ? 'PROFILE' : null;
    }
    const { approvedAt } = await tx.follow.upsert({
      where: {
        followerId_followingId: { followerId: me, followingId: target.id },
      },
      create: { followerId: me, followingId: target.id },
      update: {},
    });
    return approvedAt ? null : 'FOLLOW_REQUEST';
  });
  if (!news) return;
  await notify({
    type: 'FOLLOW',
    toProfileId: targetId,
    actorId: me,
    entityType: news,
    entityId: me,
    group: news.toLowerCase(),
  });
};

const unfollow = (actor: Actor, targetId: string) =>
  withTarget(actor, targetId, async (tx, target) => {
    const where = { followerId: actor.profile.id, followingId: target.id };
    const existing = await tx.follow.findUnique({
      where: { followerId_followingId: where },
    });
    if (!existing) return;
    await tx.follow.delete({ where: { followerId_followingId: where } });
    if (existing.approvedAt)
      await addCounts(tx, where.followerId, where.followingId, -1);
  });

/** The answer of a private profile to somebody who wants to follow it. */
const answerFollow = (actor: Actor, followerId: string, accept: boolean) =>
  withTarget(actor, followerId, async (tx, follower) => {
    const waiting = {
      followerId: follower.id,
      followingId: actor.profile.id,
      approvedAt: null,
    };
    if (!(await tx.follow.count({ where: waiting }))) {
      throw new AppError(404, 'Request not found');
    }
    if (accept) await approveFollow(tx, follower.id, actor.profile.id);
    else await tx.follow.deleteMany({ where: waiting });
  });

const befriend = async (tx: Tx, a: string, b: string) => {
  const key = friendKey(a, b);
  const { count } = await tx.friendship.createMany({
    data: key,
    skipDuplicates: true,
  });
  if (count) {
    await tx.profile.updateMany({
      where: { id: { in: [a, b] } },
      data: { friendCount: { increment: 1 } },
    });
  }
  // Friends follow each other, and need no message request.
  await approveFollow(tx, a, b);
  await approveFollow(tx, b, a);
  await tx.conversation.updateMany({
    where: { directKey: a < b ? `${a}:${b}` : `${b}:${a}` },
    data: { isRequest: false },
  });
};

const tellAboutFriend = (
  type: 'FRIEND_REQUEST' | 'FRIEND_ACCEPTED',
  toProfileId: string,
  actorId: string,
) =>
  notify({
    type,
    toProfileId,
    actorId,
    entityType: 'PROFILE',
    entityId: actorId,
    group: `${type.toLowerCase()}:${actorId}`,
  });

const sendFriendRequest = async (actor: Actor, targetId: string) => {
  await useLimit(
    'friend',
    actor.userId,
    await getSetting('friend.maxPerDay'),
    DAY,
  );
  const me = actor.profile.id;
  const news = await withTarget(actor, targetId, async (tx, target) => {
    if (actor.profile.kind === 'PAGE' || target.kind === 'PAGE') {
      throw new AppError(
        400,
        'Pages have followers, not friends',
        'PAGES_HAVE_NO_FRIENDS',
      );
    }
    const key = friendKey(me, target.id);
    if (await tx.friendship.count({ where: key })) return null;

    // Both asked: that is a yes from both.
    const answered = await tx.friendRequest.updateMany({
      where: { requesterId: target.id, addresseeId: me, status: 'PENDING' },
      data: { status: 'ACCEPTED', respondedAt: new Date() },
    });
    if (answered.count) {
      await befriend(tx, me, target.id);
      return 'FRIEND_ACCEPTED';
    }

    const pair = { requesterId: me, addresseeId: target.id };
    if (
      !(await tx.friendRequest.count({ where: { ...pair, status: 'PENDING' } }))
    ) {
      await tx.friendRequest.create({ data: pair });
      return 'FRIEND_REQUEST';
    }
    return null;
  });
  if (news) await tellAboutFriend(news, targetId, me);
};

const answerFriendRequest = async (
  actor: Actor,
  requesterId: string,
  accept: boolean,
) => {
  await withTarget(actor, requesterId, async (tx, requester) => {
    const { count } = await tx.friendRequest.updateMany({
      where: {
        requesterId: requester.id,
        addresseeId: actor.profile.id,
        status: 'PENDING',
      },
      data: {
        status: accept ? 'ACCEPTED' : 'DECLINED',
        respondedAt: new Date(),
      },
    });
    if (!count) throw new AppError(404, 'Request not found');
    if (accept) await befriend(tx, requester.id, actor.profile.id);
  });
  if (accept) {
    await tellAboutFriend('FRIEND_ACCEPTED', requesterId, actor.profile.id);
  }
};

/** Takes back an own request, or ends a friendship. The follows stay. */
const removeFriend = async (actor: Actor, targetId: string) => {
  await withTarget(actor, targetId, async (tx, target) => {
    const me = actor.profile.id;
    await tx.friendRequest.updateMany({
      where: { requesterId: me, addresseeId: target.id, status: 'PENDING' },
      data: { status: 'CANCELLED', respondedAt: new Date() },
    });
    const { count } = await tx.friendship.deleteMany({
      where: friendKey(me, target.id),
    });
    if (count) {
      await tx.profile.updateMany({
        where: { id: { in: [me, target.id] } },
        data: { friendCount: { decrement: 1 } },
      });
    }
  });
  await withdraw('FRIEND_REQUEST', targetId, actor.profile.id);
};

const mute = (actor: Actor, targetId: string) =>
  withTarget(actor, targetId, async (tx, target) => {
    await tx.mute.createMany({
      data: { muterId: actor.profile.id, mutedId: target.id },
      skipDuplicates: true,
    });
  });

const unmute = (actor: Actor, targetId: string) =>
  withTarget(actor, targetId, async (tx, target) => {
    await tx.mute.deleteMany({
      where: { muterId: actor.profile.id, mutedId: target.id },
    });
  });

/** Blocks the owner of a profile and removes every tie between all their profiles. */
const block = async (userId: string, targetId: string) => {
  const target = await prisma.profile.findFirst({
    where: { AND: [{ id: targetId }, visibilityFilter(userId)] },
  });
  if (!target) throw new AppError(404, 'Profile not found');
  if (target.ownerId === userId)
    throw new AppError(400, 'This is your own profile', 'OWN_PROFILE');

  await prisma.$transaction(async tx => {
    const profiles = await tx.profile.findMany({
      where: { ownerId: { in: [userId, target.ownerId] } },
      select: { id: true, ownerId: true },
    });
    const ids = profiles.map(p => p.id);
    await lock(tx, ids);
    await tx.block.createMany({
      data: { blockerId: userId, blockedId: target.ownerId },
      skipDuplicates: true,
    });

    const mine = {
      in: profiles.filter(p => p.ownerId === userId).map(p => p.id),
    };
    const theirs = {
      in: profiles.filter(p => p.ownerId !== userId).map(p => p.id),
    };
    await tx.follow.deleteMany({
      where: {
        OR: [
          { followerId: mine, followingId: theirs },
          { followerId: theirs, followingId: mine },
        ],
      },
    });
    await tx.friendship.deleteMany({
      where: {
        OR: [
          { profileAId: mine, profileBId: theirs },
          { profileAId: theirs, profileBId: mine },
        ],
      },
    });
    await tx.friendRequest.updateMany({
      where: {
        status: 'PENDING',
        OR: [
          { requesterId: mine, addresseeId: theirs },
          { requesterId: theirs, addresseeId: mine },
        ],
      },
      data: { status: 'CANCELLED', respondedAt: new Date() },
    });
    await tx.mute.deleteMany({
      where: {
        OR: [
          { muterId: mine, mutedId: theirs },
          { muterId: theirs, mutedId: mine },
        ],
      },
    });
    await recount(tx, ids);
  });
};

const unblock = async (userId: string, blockedId: string) => {
  await prisma.block.deleteMany({ where: { blockerId: userId, blockedId } });
};

const listBlocks = async (userId: string, { cursor, limit }: CursorQuery) => {
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.block.findMany({
    where: {
      blockerId: userId,
      blocked: { status: { not: 'DELETED' } },
      ...(after && {
        OR: [
          { createdAt: { lt: after[0] } },
          { createdAt: after[0], blockedId: { lt: after[1] } },
        ],
      }),
    },
    include: {
      blocked: {
        select: {
          fullName: true,
          profiles: {
            where: { deletedAt: null },
            orderBy: [{ isPrimary: 'desc' }, { createdAt: 'asc' }],
          },
        },
      },
    },
    orderBy: [{ createdAt: 'desc' }, { blockedId: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, b =>
    encodeCursor([b.createdAt.toISOString(), b.blockedId]),
  );
  return {
    items: page.map(b => ({
      userId: b.blockedId,
      ownerName: b.blocked.fullName,
      profileNames: b.blocked.profiles.map(p => p.name),
      blockedAt: b.createdAt.toISOString(),
    })),
    meta,
  };
};

const friendCursor = z.tuple([z.iso.datetime(), z.uuid(), z.uuid()]);
export type ListKind = 'followers' | 'following' | 'friends';

const mayOpenLists = async (actor: Actor, target: Profile) => {
  if (!target.isPrivate || target.ownerId === actor.userId) return;
  const allowed = await prisma.follow.count({
    where: {
      followerId: actor.profile.id,
      followingId: target.id,
      approvedAt: { not: null },
    },
  });
  if (!allowed)
    throw new AppError(403, 'This profile is private', 'PROFILE_PRIVATE');
};

/** People around a profile. Rows that the viewer may not see are left out. */
const listTies = async (
  actor: Actor,
  targetId: string,
  kind: ListKind,
  { cursor, limit }: CursorQuery,
) => {
  const visible = visibilityFilter(actor.userId);
  const target = await prisma.profile.findFirst({
    // The own hidden profile may still open its lists.
    where: {
      AND: [
        { id: targetId },
        { OR: [visible, { ownerId: actor.userId, deletedAt: null }] },
      ],
    },
  });
  if (!target) throw new AppError(404, 'Profile not found');
  await mayOpenLists(actor, target);

  const after =
    cursor && kind !== 'friends' ? decodeCursor(cursor, timeCursor) : null;
  const older = <K extends string>(idField: K) =>
    after
      ? {
          OR: [
            { createdAt: { lt: after[0] } },
            { createdAt: after[0], [idField]: { lt: after[1] } },
          ],
        }
      : {};
  const take = limit + 1;

  let rows: { createdAt: Date; key: string; profile: WithOwner }[];
  if (kind === 'friends') {
    // No single column holds "the other one", so both ids break ties here.
    const last = cursor ? decodeCursor(cursor, friendCursor) : null;
    const found = await prisma.friendship.findMany({
      where: {
        AND: [
          {
            OR: [
              { profileAId: target.id, profileB: visible },
              { profileBId: target.id, profileA: visible },
            ],
          },
          last
            ? {
                OR: [
                  { createdAt: { lt: last[0] } },
                  { createdAt: last[0], profileAId: { lt: last[1] } },
                  {
                    createdAt: last[0],
                    profileAId: last[1],
                    profileBId: { lt: last[2] },
                  },
                ],
              }
            : {},
        ],
      },
      include: { profileA: withOwnerName, profileB: withOwnerName },
      orderBy: [
        { createdAt: 'desc' },
        { profileAId: 'desc' },
        { profileBId: 'desc' },
      ],
      take,
    });
    const { page, meta } = cutPage(found, limit, f =>
      encodeCursor([f.createdAt.toISOString(), f.profileAId, f.profileBId]),
    );
    const friends = page.map(f =>
      f.profileAId === target.id ? f.profileB : f.profileA,
    );
    return { items: await toSummaries(actor, friends), meta };
  } else {
    const [own, other] =
      kind === 'followers'
        ? (['followingId', 'followerId'] as const)
        : (['followerId', 'followingId'] as const);
    const side = kind === 'followers' ? 'follower' : 'following';
    const found = await prisma.follow.findMany({
      where: {
        [own]: target.id,
        approvedAt: { not: null },
        [side]: visible,
        ...older(other),
      },
      include: { follower: withOwnerName, following: withOwnerName },
      orderBy: [{ createdAt: 'desc' }, { [other]: 'desc' }],
      take,
    });
    rows = found.map(f => ({
      createdAt: f.createdAt,
      key: f[other],
      profile: f[side],
    }));
  }
  const { page, meta } = cutPage(rows, limit, r =>
    encodeCursor([r.createdAt.toISOString(), r.key]),
  );
  return {
    items: await toSummaries(
      actor,
      page.map(r => r.profile),
    ),
    meta,
  };
};

/** Friend requests and, for a private profile, people who want to follow it. */
const listRequests = async (
  actor: Actor,
  kind: 'friends' | 'followers' | 'sent',
  { cursor, limit }: CursorQuery,
) => {
  const visible = visibilityFilter(actor.userId);
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const me = actor.profile.id;
  let rows: { createdAt: Date; key: string; profile: WithOwner }[];

  if (kind === 'followers') {
    const found = await prisma.follow.findMany({
      where: {
        followingId: me,
        approvedAt: null,
        follower: visible,
        ...(after && {
          OR: [
            { createdAt: { lt: after[0] } },
            { createdAt: after[0], followerId: { lt: after[1] } },
          ],
        }),
      },
      include: { follower: withOwnerName },
      orderBy: [{ createdAt: 'desc' }, { followerId: 'desc' }],
      take: limit + 1,
    });
    rows = found.map(f => ({
      createdAt: f.createdAt,
      key: f.followerId,
      profile: f.follower,
    }));
  } else {
    const received = kind === 'friends';
    const found = await prisma.friendRequest.findMany({
      where: {
        status: 'PENDING',
        ...(received
          ? { addresseeId: me, requester: visible }
          : { requesterId: me, addressee: visible }),
        ...(after && {
          OR: [
            { createdAt: { lt: after[0] } },
            { createdAt: after[0], id: { lt: after[1] } },
          ],
        }),
      },
      include: { requester: withOwnerName, addressee: withOwnerName },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: limit + 1,
    });
    rows = found.map(r => ({
      createdAt: r.createdAt,
      key: r.id,
      profile: received ? r.requester : r.addressee,
    }));
  }
  const { page, meta } = cutPage(rows, limit, r =>
    encodeCursor([r.createdAt.toISOString(), r.key]),
  );
  return {
    items: await toSummaries(
      actor,
      page.map(r => r.profile),
    ),
    meta,
  };
};

export const SocialService = {
  answerFollow,
  answerFriendRequest,
  approveFollow,
  block,
  follow,
  listBlocks,
  listRequests,
  listTies,
  lock,
  mute,
  removeFriend,
  sendFriendRequest,
  unblock,
  unfollow,
  unmute,
};
