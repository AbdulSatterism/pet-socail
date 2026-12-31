import { Worker } from 'bullmq';
import { processImage } from '@/app/modules/media/image.processor';
import { processVideo } from '@/app/modules/media/video.processor';
import {
  deliverAnnouncement,
  deliverNotification,
} from '@/app/modules/notifications/deliver';
import type { NotifyJob } from '@/app/modules/notifications/notify';
import { deliverPush, type PushJob } from '@/app/modules/notifications/push';
import { emailHelper } from '@/helpers/emailHelper';
import { realtime } from '@/realtime/emitter';
import { SYSTEM_ROOM } from '@/realtime/events';
import { type EmailJob, renderEmail } from '@/shared/emailTemplate';
import { logger } from '@/shared/logger';
import { createRedis } from '@/util/redis';
import {
  type AnnouncementJob,
  EMAIL_QUEUE,
  MAINTENANCE_QUEUE,
  maintenanceQueue,
  MEDIA_QUEUE,
  type MediaJob,
  NOTIFICATION_QUEUE,
  type PingJob,
  PUSH_QUEUE,
  queueConnection,
  SYSTEM_QUEUE,
} from '.';
import { cleanup } from './cleanup';

export const HEARTBEAT_KEY = 'worker:heartbeat';
const HEARTBEAT_SECONDS = 10;

/** Starts every worker and returns a function that stops them cleanly. */
export const startWorkers = async () => {
  const redis = createRedis('worker');

  const system = new Worker<PingJob, void, 'ping'>(
    SYSTEM_QUEUE,
    async job => {
      realtime().to(SYSTEM_ROOM).emit('system:pong', {
        requestId: job.data.requestId,
        requestedAt: job.data.requestedAt,
        processedAt: new Date().toISOString(),
      });
    },
    { connection: queueConnection },
  );

  const email = new Worker<EmailJob>(
    EMAIL_QUEUE,
    job => emailHelper.sendEmail(renderEmail(job.data)),
    { connection: queueConnection, concurrency: 5 },
  );
  const media = new Worker<MediaJob>(
    MEDIA_QUEUE,
    job =>
      job.name === 'video'
        ? processVideo(job.data.mediaId)
        : processImage(job.data.mediaId),
    {
      connection: queueConnection,
      concurrency: 2,
    },
  );
  const notifications = new Worker<NotifyJob | AnnouncementJob>(
    NOTIFICATION_QUEUE,
    ({ data }) =>
      'announcementId' in data
        ? deliverAnnouncement(data.announcementId)
        : deliverNotification(data),
    { connection: queueConnection, concurrency: 5 },
  );
  const push = new Worker<PushJob>(PUSH_QUEUE, job => deliverPush(job.data), {
    connection: queueConnection,
    concurrency: 10,
  });
  const maintenance = new Worker(MAINTENANCE_QUEUE, () => cleanup(), {
    connection: queueConnection,
  });
  await maintenanceQueue.upsertJobScheduler(
    'nightly-cleanup',
    { pattern: '30 3 * * *', tz: 'Asia/Dhaka' },
    { name: 'cleanup', data: {} },
  );

  const workers = [
    system,
    email,
    media,
    notifications,
    push,
    maintenance,
  ] as unknown as Worker[];
  for (const worker of workers) {
    worker.on('completed', job =>
      logger.info(
        { queue: worker.name, job: job.name, jobId: job.id },
        'job done',
      ),
    );
    worker.on('failed', (job, err) =>
      logger.error(
        {
          queue: worker.name,
          job: job?.name,
          jobId: job?.id,
          attempt: job?.attemptsMade,
          err,
        },
        'job failed',
      ),
    );
    worker.on('error', err =>
      logger.error({ queue: worker.name, err: err.message }, 'worker error'),
    );
  }

  const beat = () =>
    redis
      .set(HEARTBEAT_KEY, new Date().toISOString(), 'EX', HEARTBEAT_SECONDS * 3)
      .catch(err => logger.warn({ err: err.message }, 'heartbeat failed'));
  await beat();
  const timer = setInterval(beat, HEARTBEAT_SECONDS * 1000);

  await Promise.all(workers.map(w => w.waitUntilReady()));

  return async () => {
    clearInterval(timer);
    await Promise.all(workers.map(w => w.close()));
    await redis.del(HEARTBEAT_KEY);
    redis.disconnect();
  };
};
