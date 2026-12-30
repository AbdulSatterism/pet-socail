import { Queue, type ConnectionOptions, type JobsOptions } from 'bullmq';
import config from '@/config';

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

export const closeQueues = () => systemQueue.close();
