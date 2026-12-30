import { Queue, type ConnectionOptions, type JobsOptions } from 'bullmq';
import config from '@/config';
import type { EmailJob } from '@/shared/emailTemplate';

export const queueConnection: ConnectionOptions = {
  url: config.redis_url,
  maxRetriesPerRequest: null,
};

/** Retry 5 times with exponential backoff and keep failed jobs for inspection. */
export const defaultJobOptions: JobsOptions = {
  attempts: 5,
  backoff: { type: 'exponential', delay: 1000 },
  removeOnComplete: { age: 24 * 3600, count: 1000 },
  removeOnFail: false,
};

export const SYSTEM_QUEUE = 'system';
export type PingJob = { requestId: string; requestedAt: string };

/** Checks the whole chain: API -> Redis -> worker -> Socket.IO -> client. */
export const systemQueue = new Queue<PingJob, void, 'ping'>(SYSTEM_QUEUE, {
  connection: queueConnection,
  defaultJobOptions,
});

export const EMAIL_QUEUE = 'email';
export const emailQueue = new Queue<EmailJob, void, EmailJob['template']>(
  EMAIL_QUEUE,
  {
    connection: queueConnection,
    // These jobs hold login codes, so they are not kept.
    defaultJobOptions: {
      ...defaultJobOptions,
      removeOnComplete: true,
      removeOnFail: { age: 24 * 3600 },
    },
  },
);

export const MEDIA_QUEUE = 'media';
export type MediaJob = { mediaId: string };
export const mediaQueue = new Queue<MediaJob, void, 'image'>(MEDIA_QUEUE, {
  connection: queueConnection,
  defaultJobOptions,
});

export const MAINTENANCE_QUEUE = 'maintenance';
export const maintenanceQueue = new Queue<object, void>(
  MAINTENANCE_QUEUE,
  {
    connection: queueConnection,
    defaultJobOptions,
  },
);

export const closeQueues = () =>
  Promise.all(
    [systemQueue, emailQueue, mediaQueue, maintenanceQueue].map(q => q.close()),
  );
