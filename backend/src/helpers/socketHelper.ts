import type { Server as HttpServer } from 'node:http';
import { createAdapter } from '@socket.io/redis-adapter';
import { Server } from 'socket.io';
import config from '../config';
import {
  type ClientToServerEvents,
  type ServerToClientEvents,
  SYSTEM_ROOM,
  userRoom,
} from '../realtime/events';
import { logger } from '../shared/logger';
import { createRedis } from '../util/redis';
import { jwtHelper } from './jwtHelper';

type SocketData = { userId?: string };

/** Clients never choose rooms; the server joins them after checking the token. */
const start = (httpServer: HttpServer) => {
  const pub = createRedis('socket-pub');
  const sub = createRedis('socket-sub');

  const io = new Server<
    ClientToServerEvents,
    ServerToClientEvents,
    Record<string, never>,
    SocketData
  >(httpServer, {
    adapter: createAdapter(pub, sub),
    cors: { origin: config.cors_origins, credentials: true },
    maxHttpBufferSize: 100_000,
  });

  io.use((socket, next) => {
    const token = socket.handshake.auth?.token;
    if (typeof token === 'string' && token) {
      try {
        const claims = jwtHelper.verifyToken(token, config.jwt.access_secret);
        if (typeof claims.sub !== 'string') throw new Error('no subject');
        socket.data.userId = claims.sub;
        return next();
      } catch {
        return next(new Error('UNAUTHENTICATED'));
      }
    }
    // Guests may connect in development only, to run the connection check.
    return next(config.is_production ? new Error('UNAUTHENTICATED') : undefined);
  });

  io.on('connection', async socket => {
    const { userId } = socket.data;
    if (userId) await socket.join(userRoom(userId));
    if (!config.is_production) await socket.join(SYSTEM_ROOM);
    logger.debug({ socketId: socket.id }, 'socket connected');
  });

  const close = async () => {
    await io.close();
    pub.disconnect();
    sub.disconnect();
  };
  return { io, close };
};

export const socketHelper = { start };
