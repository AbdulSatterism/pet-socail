import { readFileSync } from 'node:fs';
import { JWT } from 'google-auth-library';
import { z } from 'zod';
import config from '@/config';
import { pushQueue } from '@/queues';
import { isOnline } from '@/realtime/presence';
import { logger } from '@/shared/logger';
import { prisma } from '@/util/db';

export const PUSH_CATEGORIES = [
  'MESSAGES',
  'FRIENDS',
  'REACTIONS',
  'COMMENTS',
  'ANNOUNCEMENTS',
] as const;
export type PushCategory = (typeof PUSH_CATEGORIES)[number];

export type PushJob = {
  userId: string;
  /** Null cannot be turned off, such as a decision of a moderator. */
  category: PushCategory | null;
  title: string;
  body: string;
  /** Tells the app which page to open. */
  data: Record<string, string>;
};

/** Longer than it takes to notice that a phone has lost its connection. */
const LOOK_AGAIN_MS = 50_000;

/**
 * An open app shows news itself, so only absent users get a push. A phone without network
 * still counts as open for a moment; the job for it waits and then looks again.
 */
export const queuePush = async (job: PushJob) => {
  const delay = (await isOnline(job.userId)) ? LOOK_AGAIN_MS : 0;
  await pushQueue.add('push', job, { delay });
};

/** The message may have been read while the job was waiting. */
const isRead = async ({ entityType, entityId, profileId }: PushJob['data']) => {
  if (entityType !== 'CHAT') return false;
  const unread = await prisma.conversationMember.count({
    where: {
      profileId,
      unreadCount: { gt: 0 },
      conversation: { members: { some: { profileId: entityId } } },
    },
  });
  return unread === 0;
};

const account = z.object({
  project_id: z.string(),
  client_email: z.string(),
  private_key: z.string(),
});
const firebase = (() => {
  if (!config.firebase_credentials_file) return null;
  const { project_id, client_email, private_key } = account.parse(
    JSON.parse(readFileSync(config.firebase_credentials_file, 'utf8')),
  );
  const client = new JWT({
    email: client_email,
    key: private_key,
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  });
  return {
    client,
    url: `https://fcm.googleapis.com/v1/projects/${project_id}/messages:send`,
  };
})();

type Sent = 'sent' | 'dead';
/** One message to one phone. An object, so tests can replace `send`. */
export const Fcm = {
  isReady: Boolean(firebase),
  async send(token: string, job: PushJob): Promise<Sent> {
    if (!firebase) throw new Error('Firebase is not set up');
    const res = await firebase.client.request({
      url: firebase.url,
      method: 'POST',
      validateStatus: () => true,
      data: {
        message: {
          // The app registers with its Firebase installation id.
          fid: token,
          notification: { title: job.title, body: job.body },
          data: job.data,
          android: { priority: 'HIGH' },
          apns: { payload: { aps: { sound: 'default' } } },
        },
      },
    });
    if (res.status === 200) return 'sent';
    // The app was removed, or registered with another project. Any other refusal, such as
    // a service account without rights, says nothing about the phone.
    const answer = JSON.stringify(res.data);
    if (/"(UNREGISTERED|SENDER_ID_MISMATCH)"/.test(answer)) return 'dead';
    throw new Error(`FCM answered ${res.status}`);
  },
};

/** The push job. Without Firebase it writes a line to the log, never the text. */
export const deliverPush = async (job: PushJob) => {
  const user = await prisma.user.findUnique({
    where: { id: job.userId },
    include: { devices: true },
  });
  if (user?.status !== 'ACTIVE') return;
  if (job.category && user.mutedPush.includes(job.category)) return;
  if ((await isOnline(job.userId)) || (await isRead(job.data))) return;

  const about = {
    category: job.category,
    entity: job.data.entityType,
    devices: user.devices.length,
  };
  if (!Fcm.isReady) {
    logger.info(about, 'push not sent: Firebase is not set up');
    return;
  }
  const results = await Promise.allSettled(
    user.devices.map(d => Fcm.send(d.token, job)),
  );
  const dead = user.devices.filter((_, i) => {
    const result = results[i]!;
    return result.status === 'fulfilled' && result.value === 'dead';
  });
  if (dead.length) {
    await prisma.deviceToken.deleteMany({
      where: { id: { in: dead.map(d => d.id) } },
    });
  }
  // Trying again would send twice to phones that have it, so only a full failure is retried.
  const failed = results.filter(r => r.status === 'rejected');
  if (failed.length && failed.length === results.length)
    throw failed[0]!.reason;
  logger.info(
    { ...about, dead: dead.length, failed: failed.length },
    'push sent',
  );
};
