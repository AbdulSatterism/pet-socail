import { realtime } from '@/realtime/emitter';
import { userRoom } from '@/realtime/events';
import { type NotificationType, prisma } from '@/util/db';
import { visibilityFilter } from '../profiles/visibility';
import type { NotifyJob } from './notify';
import { type PushCategory, queuePush } from './push';

const DAY = 86_400_000;

const CATEGORY: Partial<Record<NotificationType, PushCategory>> = {
  FOLLOW: 'FRIENDS',
  FRIEND_REQUEST: 'FRIENDS',
  FRIEND_ACCEPTED: 'FRIENDS',
  POST_REACTION: 'REACTIONS',
  COMMENT: 'COMMENTS',
  COMMENT_REPLY: 'COMMENTS',
  MENTION: 'COMMENTS',
  ANNOUNCEMENT: 'ANNOUNCEMENTS',
};

/** Push text. The app writes its own text from the type, so it can be translated. */
const pushText = (
  job: NotifyJob,
  actor: string,
  others: number,
  pet: string,
) => {
  const who = others
    ? `${actor} and ${others} ${others === 1 ? 'other' : 'others'}`
    : actor;
  switch (job.type) {
    case 'FOLLOW':
      return job.entityType === 'FOLLOW_REQUEST'
        ? `${who} wants to follow ${pet}`
        : `${who} started following ${pet}`;
    case 'FRIEND_REQUEST':
      return `${who} sent ${pet} a friend request`;
    case 'FRIEND_ACCEPTED':
      return `${who} and ${pet} are friends now`;
    case 'POST_REACTION':
      return `${who} gave ${pet}'s post a paw`;
    case 'COMMENT':
      return `${who} commented on ${pet}'s post`;
    case 'COMMENT_REPLY':
      return `${who} replied to ${pet}`;
    case 'MENTION':
      return `${who} mentioned ${pet}`;
    default:
      return job.body ?? '';
  }
};

/**
 * Decides whether the owner should hear about something, adds it to an unread row of the
 * same group, and sends a push. A repeated job changes nothing the second time.
 */
export const deliverNotification = async (job: NotifyJob) => {
  const profile = await prisma.profile.findFirst({
    where: { id: job.toProfileId, deletedAt: null },
    include: { owner: true },
  });
  if (!profile || profile.owner.status !== 'ACTIVE') return;
  const { ownerId } = profile;

  let actorName = '';
  if (job.actorId) {
    const actor = await prisma.profile.findFirst({
      // Not from a blocked or suspended owner, and not from a muted profile.
      where: {
        AND: [
          { id: job.actorId, mutesReceived: { none: { muterId: profile.id } } },
          visibilityFilter(ownerId),
        ],
      },
    });
    if (!actor || actor.ownerId === ownerId) return;
    actorName = actor.name;
  }

  const groupKey = `${job.group}:${profile.id}`;
  if (job.actorId) {
    // Taking a paw back and giving it again is not news.
    const known = await prisma.notification.count({
      where: {
        userId: ownerId,
        groupKey,
        actorIds: { has: job.actorId },
        createdAt: { gt: new Date(Date.now() - DAY) },
      },
    });
    if (known) return;
  }

  const open = await prisma.notification.findFirst({
    where: { userId: ownerId, groupKey, readAt: null },
  });
  const actorIds = [
    ...(open?.actorIds ?? []),
    ...(job.actorId ? [job.actorId] : []),
  ];
  const news = {
    actorId: job.actorId,
    actorIds,
    title: job.title,
    body: job.body?.slice(0, 500),
    createdAt: new Date(),
  };
  if (open)
    await prisma.notification.update({ where: { id: open.id }, data: news });
  else {
    // Two first ones at one moment: the unique index stops the second, and its job runs again.
    await prisma.notification.create({
      data: {
        ...news,
        userId: ownerId,
        profileId: profile.id,
        type: job.type,
        entityType: job.entityType,
        entityId: job.entityId,
        groupKey,
      },
    });
  }
  realtime().to(userRoom(ownerId)).emit('counters');
  await queuePush({
    userId: ownerId,
    category: CATEGORY[job.type] ?? null,
    title: job.title ?? 'BarkSocial',
    body: pushText(
      job,
      actorName,
      Math.max(actorIds.length - 1, 0),
      profile.name,
    ),
    data: {
      type: job.type,
      profileId: profile.id,
      entityType: job.entityType ?? '',
      entityId: job.entityId ?? '',
    },
  });
};

/** Sends one announcement to its segment. Going on after a stop never repeats a user. */
export const deliverAnnouncement = async (id: string) => {
  const announcement = await prisma.announcement.findUnique({ where: { id } });
  if (!announcement || announcement.sentAt) return;
  const { title, body, cityId, species } = announcement;
  const groupKey = `announcement:${id}`;
  const where = {
    status: 'ACTIVE',
    ...(cityId && { cityId }),
    ...(species && { profiles: { some: { species, deletedAt: null } } }),
  } as const;

  for (let after = ''; ; ) {
    const users = await prisma.user.findMany({
      where: { ...where, ...(after && { id: { gt: after } }) },
      select: { id: true },
      orderBy: { id: 'asc' },
      take: 500,
    });
    if (!users.length) break;
    after = users.at(-1)!.id;
    const done = await prisma.notification.findMany({
      where: { groupKey, userId: { in: users.map(u => u.id) } },
      select: { userId: true },
    });
    const known = new Set(done.map(d => d.userId));
    const fresh = users.filter(u => !known.has(u.id));
    await prisma.notification.createMany({
      data: fresh.map(u => ({
        userId: u.id,
        type: 'ANNOUNCEMENT' as const,
        title,
        body,
        groupKey,
      })),
      skipDuplicates: true,
    });
    for (const { id: userId } of fresh) {
      realtime().to(userRoom(userId)).emit('counters');
      await queuePush({
        userId,
        category: 'ANNOUNCEMENTS',
        title,
        body,
        data: {
          type: 'ANNOUNCEMENT',
          profileId: '',
          entityType: '',
          entityId: '',
        },
      });
    }
  }
  const recipients = await prisma.notification.count({ where: { groupKey } });
  await prisma.announcement.update({
    where: { id },
    data: { recipients, sentAt: new Date() },
  });
};
