import { Emitter } from '@socket.io/redis-emitter';
import type { Redis } from 'ioredis';
import type { ServerToClientEvents } from './events';

/** Lets the worker process send socket events without running a socket server. */
export const createWorkerEmitter = (redis: Redis) =>
  new Emitter<ServerToClientEvents>(redis);
