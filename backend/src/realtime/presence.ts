import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { realtime } from './emitter';
import { userRoom } from './events';

/** Longer than two heartbeats, so one that is late does not make a user look away. */
const SECONDS = 70;
export const PRESENCE_BEAT_MS = 30_000;
const key = (userId: string) => `presence:${userId}`;

export const markOnline = (userId: string) =>
  redis.set(key(userId), '1', 'EX', SECONDS);
export const markOffline = (userId: string) => redis.del(key(userId));

export const isOnline = async (userId: string) =>
  (await redis.exists(key(userId))) === 1;
export const whoIsOnline = async (userIds: string[]) => {
  if (!userIds.length) return new Set<string>();
  const found = await redis.mget(userIds.map(key));
  return new Set(userIds.filter((_, i) => found[i]));
};

/** Tells the people this user has accepted chats with, the 200 latest of them. */
export const announcePresence = async (userId: string, online: boolean) => {
  const chats = await prisma.conversation.findMany({
    where: {
      isRequest: false,
      members: { some: { profile: { ownerId: userId } } },
    },
    include: {
      members: { include: { profile: { select: { ownerId: true } } } },
    },
    orderBy: { lastMessageAt: 'desc' },
    take: 200,
  });
  const byOwner = new Map<string, string[]>();
  for (const { members } of chats) {
    const mine = members.find(m => m.profile.ownerId === userId);
    const other = members.find(m => m.profile.ownerId !== userId);
    if (!mine || !other) continue;
    const { ownerId } = other.profile;
    byOwner.set(ownerId, [...(byOwner.get(ownerId) ?? []), mine.profileId]);
  }
  for (const [ownerId, profileIds] of byOwner) {
    realtime().to(userRoom(ownerId)).emit('presence', { profileIds, online });
  }
};
