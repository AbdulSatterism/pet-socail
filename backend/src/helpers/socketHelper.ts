import type { Server as HttpServer } from 'node:http';
import { createAdapter } from '@socket.io/redis-adapter';
import { Server } from 'socket.io';
import { SessionService } from '../app/modules/auth/session.service';
import config from '../config';
import {
  type ClientToServerEvents,
  type ServerToClientEvents,
  SYSTEM_ROOM,
  userRoom,
} from '../realtime/events';
import { listenToChat } from '../realtime/chatSocket';
import {
  announcePresence,
  markOffline,
  markOnline,
  PRESENCE_BEAT_MS,
} from '../realtime/presence';
import { logger } from '../shared/logger';
import { createRedis } from '../util/redis';

const failed = (err: unknown) => logger.warn({ err }, 'presence failed');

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

  io.use(async (socket, next) => {
    const token = socket.handshake.auth?.token;
    if (typeof token === 'string' && token) {
      try {
        const { user } = await SessionService.authenticate(token);
        socket.data.userId = user.id;
        return next();
      } catch {
        return next(new Error('UNAUTHENTICATED'));
      }
    }
    // Guests may connect in development only, to run the connection check.
    return next(
      config.is_production ? new Error('UNAUTHENTICATED') : undefined,
    );
  });

  io.on('connection', async socket => {
    const { userId } = socket.data;
    if (userId) {
      await socket.join(userRoom(userId));
      listenToChat(socket, userId);
      await markOnline(userId);
      announcePresence(userId, true).catch(failed);
      socket.on('disconnect', async () => {
        // Another phone or another API process may still be connected.
        try {
          if ((await io.in(userRoom(userId)).fetchSockets()).length) return;
          await markOffline(userId);
          await announcePresence(userId, false);
        } catch (err) {
          failed(err);
        }
      });
    }
    if (!config.is_production) await socket.join(SYSTEM_ROOM);
    logger.debug({ socketId: socket.id }, 'socket connected');
  });

  const beat = setInterval(() => {
    const here = new Set(
      [...io.sockets.sockets.values()].map(s => s.data.userId),
    );
    for (const userId of here) if (userId) markOnline(userId).catch(failed);
  }, PRESENCE_BEAT_MS);

  const close = async () => {
    clearInterval(beat);
    await io.close();
    pub.disconnect();
    sub.disconnect();
  };
  return { io, close };
};

export const socketHelper = { start };
