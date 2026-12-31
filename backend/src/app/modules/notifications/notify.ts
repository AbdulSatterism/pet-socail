import { notificationQueue } from '@/queues';
import { logger } from '@/shared/logger';
import { type NotificationType, prisma } from '@/util/db';

export type EntityType =
  | 'PROFILE'
  | 'FOLLOW_REQUEST'
  | 'POST'
  | 'COMMENT'
  | 'CHAT';
export type NotifyJob = {
  type: NotificationType;
  /** The pet or page it is for. */
  toProfileId: string;
  actorId?: string;
  entityType?: EntityType;
  entityId?: string;
  title?: string;
  body?: string;
  /** Same thing, one row: "Ghost and 12 others". */
  group: string;
};

/**
 * Call after the change is saved. The worker decides who gets it. A failure here must not
 * undo or fail what the user did.
 */
export const notify = async (job: NotifyJob) => {
  try {
    await notificationQueue.add('notify', job);
  } catch (err) {
    logger.error({ err, type: job.type }, 'notification was not queued');
  }
};

/** Takes an unread one back, for example after a friend request was cancelled. */
export const withdraw = async (
  type: NotificationType,
  toProfileId: string,
  actorId: string,
) => {
  await prisma.notification.deleteMany({
    where: { type, profileId: toProfileId, actorId, readAt: null },
  });
};

const HANDLE = /(?<![\w@])@([a-z0-9_]{2,40})/gi;
export const mentionsIn = (text: string | null | undefined) =>
  [
    ...new Set(
      [...(text ?? '').matchAll(HANDLE)].map(m => m[1]!.toLowerCase()),
    ),
  ].slice(0, 10);

/** `except` already hears about it in another way. */
export const notifyMentions = async (
  text: string | null | undefined,
  actorId: string,
  postId: string,
  except: string[] = [],
) => {
  const handles = mentionsIn(text);
  if (!handles.length) return;
  const profiles = await prisma.profile.findMany({
    where: { handle: { in: handles }, id: { notIn: [...except, actorId] } },
    select: { id: true },
  });
  for (const { id } of profiles) {
    await notify({
      type: 'MENTION',
      toProfileId: id,
      actorId,
      entityType: 'POST',
      entityId: postId,
      body: text?.slice(0, 140),
      group: `mention:${postId}:${actorId}`,
    });
  }
};
