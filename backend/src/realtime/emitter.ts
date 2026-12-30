import { Emitter } from '@socket.io/redis-emitter';
import { redis } from '@/util/redis';
import type { ServerToClientEvents } from './events';

let emitter: Emitter<ServerToClientEvents> | undefined;

/** Sends socket events from any process, with or without a socket server in it. */
export const realtime = () =>
  (emitter ??= new Emitter<ServerToClientEvents>(redis));
