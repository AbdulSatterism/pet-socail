import type { Request, RequestHandler } from 'express';
import { redis } from '@/util/redis';
import AppError from '../errors/AppError';

type Options = {
  name: string;
  limit: number;
  windowSeconds: number;
  key?: (req: Request) => string;
};

// INCR and EXPIRE in one step, so a crash between them cannot lock a key forever.
const HIT = `
local n = redis.call('INCR', KEYS[1])
if n == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end
return { n, redis.call('TTL', KEYS[1]) }`;

/** Fixed-window limit kept in Redis, so it holds across several API processes. */
const rateLimit =
  ({ name, limit, windowSeconds, key = req => req.ip ?? 'unknown' }: Options): RequestHandler =>
  async (req, res, next) => {
    const [count, ttl] = (await redis.eval(
      HIT,
      1,
      `rl:${name}:${key(req)}`,
      windowSeconds,
    )) as [number, number];

    if (count > limit) {
      res.setHeader('Retry-After', String(Math.max(ttl, 1)));
      throw new AppError(429, 'Too many attempts. Please wait and try again.', 'RATE_LIMITED', {
        retryAfterSeconds: Math.max(ttl, 1),
      });
    }
    next();
  };

export default rateLimit;
