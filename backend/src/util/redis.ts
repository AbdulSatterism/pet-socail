import { Redis } from 'ioredis';
import config from '@/config';
import { logger } from '@/shared/logger';

/** A new connection. Pub/sub and BullMQ need their own, so callers must close it. */
export const createRedis = (name: string) => {
  const client = new Redis(config.redis_url, {
    // BullMQ requires null: commands wait for a reconnect instead of failing.
    maxRetriesPerRequest: null,
    connectionName: `barksocial-${name}`,
  });
  client.on('error', err => logger.error({ err: err.message, name }, 'redis error'));
  return client;
};

/** Shared connection for caching and rate limits. It fails fast while Redis is down. */
export const redis = new Redis(config.redis_url, {
  maxRetriesPerRequest: 1,
  connectionName: 'barksocial-main',
});
redis.on('error', err => logger.error({ err: err.message }, 'redis error'));
