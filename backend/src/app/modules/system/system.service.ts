import { randomUUID } from 'node:crypto';
import { systemQueue } from '@/queues';
import { HEARTBEAT_KEY } from '@/queues/workers';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';

type Check = 'up' | 'down';

const check = async (probe: () => Promise<unknown>): Promise<Check> => {
  let timer: NodeJS.Timeout | undefined;
  try {
    await Promise.race([
      probe(),
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error('timeout')), 2000);
      }),
    ]);
    return 'up';
  } catch {
    return 'down';
  } finally {
    clearTimeout(timer);
  }
};

const status = async () => {
  const [database, cache, worker] = await Promise.all([
    check(() => prisma.$queryRaw`SELECT 1`),
    check(() => redis.ping()),
    check(async () => {
      if (!(await redis.exists(HEARTBEAT_KEY))) throw new Error('no heartbeat');
    }),
  ]);
  return { database, redis: cache, worker };
};

const ping = async () => {
  const requestId = randomUUID();
  await systemQueue.add('ping', {
    requestId,
    requestedAt: new Date().toISOString(),
  });
  return { requestId };
};

export const SystemService = { status, ping };
