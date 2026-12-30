import { createServer } from 'node:http';
import app from './app';
import config from './config';
import { socketHelper } from './helpers/socketHelper';
import { closeQueues } from './queues';
import { logger } from './shared/logger';
import { prisma } from './util/db';
import { redis } from './util/redis';
import { onShutdown } from './util/shutdown';

const server = createServer(app);
const sockets = socketHelper.start(server);

onShutdown(async () => {
  await sockets.close(); // also closes the HTTP server
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

server.listen(config.port, config.host, () => {
  logger.info(`API ready on http://localhost:${config.port}`);
  if (!config.is_production) logger.info(`Docs on http://localhost:${config.port}/docs`);
});
