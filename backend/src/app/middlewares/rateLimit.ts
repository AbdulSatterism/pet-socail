import type { Request, RequestHandler, Response } from 'express';
import { redis } from '@/util/redis';
import AppError from '../errors/AppError';

// INCR and EXPIRE in one step, so a crash between them cannot lock a key forever.
const HIT = `
local n = redis.call('INCR', KEYS[1])
if n == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end
return { n, redis.call('TTL', KEYS[1]) }`;

/** Counts one use in a fixed window and throws RATE_LIMITED above the limit. */
export const useLimit = async (
  name: string,
  key: string,
  limit: number,
  windowSeconds: number,
) => {
  const [count, ttl] = (await redis.eval(
    HIT,
    1,
    `rl:${name}:${key}`,
    windowSeconds,
  )) as [number, number];
  if (count > limit) {
    throw new AppError(
      429,
      'Too many attempts. Please wait and try again.',
      'RATE_LIMITED',
      {
        retryAfterSeconds: Math.max(ttl, 1),
      },
    );
  }
};

type Options = {
  name: string;
  limit: number | (() => Promise<number>);
  windowSeconds: number;
  key?: (req: Request, res: Response) => string;
};

/** Kept in Redis, so the limit holds across several API processes. */
const rateLimit =
  ({
    name,
    limit,
    windowSeconds,
    key = req => req.ip ?? 'unknown',
  }: Options): RequestHandler =>
  async (req, res, next) => {
    const max = typeof limit === 'number' ? limit : await limit();
    await useLimit(name, key(req, res), max, windowSeconds);
    next();
  };

export default rateLimit;
