import { closeQueues } from './queues';
import { startWorkers } from './queues/workers';
import { logger } from './shared/logger';
import { prisma } from './util/db';
import { redis } from './util/redis';
import { onShutdown } from './util/shutdown';

const stopWorkers = await startWorkers();

onShutdown(async () => {
  await stopWorkers();
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

logger.info('Worker ready');
