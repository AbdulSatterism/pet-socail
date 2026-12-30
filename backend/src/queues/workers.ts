import { Worker } from 'bullmq';
import { createWorkerEmitter } from '@/realtime/emitter';
import { SYSTEM_ROOM } from '@/realtime/events';
import { logger } from '@/shared/logger';
import { createRedis } from '@/util/redis';
import { type PingJob, queueConnection, SYSTEM_QUEUE } from '.';

export const HEARTBEAT_KEY = 'worker:heartbeat';
const HEARTBEAT_SECONDS = 10;

/** Starts every worker and returns a function that stops them cleanly. */
export const startWorkers = async () => {
  const redis = createRedis('worker');
  const emitter = createWorkerEmitter(redis);

  const system = new Worker<PingJob, void, 'ping'>(
    SYSTEM_QUEUE,
    async job => {
      emitter.to(SYSTEM_ROOM).emit('system:pong', {
        requestId: job.data.requestId,
        requestedAt: job.data.requestedAt,
        processedAt: new Date().toISOString(),
      });
    },
    { connection: queueConnection },
  );

  const workers = [system];
  for (const worker of workers) {
    worker.on('completed', job =>
      logger.info({ queue: worker.name, job: job.name, jobId: job.id }, 'job done'),
    );
    worker.on('failed', (job, err) =>
      logger.error(
        { queue: worker.name, job: job?.name, jobId: job?.id, attempt: job?.attemptsMade, err },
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
