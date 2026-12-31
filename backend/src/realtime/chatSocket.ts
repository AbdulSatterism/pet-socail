import type { Socket } from 'socket.io';
import { z } from 'zod';
import { toAppError } from '@/app/middlewares/globalErrorHandler';
import { loadActor } from '@/app/middlewares/actAs';
import { ChatService } from '@/app/modules/chat/chat.service';
import { logger } from '@/shared/logger';
import type { Ack, ClientToServerEvents, ServerToClientEvents } from './events';

type ChatSocket = Socket<ClientToServerEvents, ServerToClientEvents>;

const acting = { profileId: z.uuid() };
const text = z.string().trim().min(1).max(4000);
const base = { ...acting, to: z.uuid(), clientId: z.uuid() };
const sendSchema = z.discriminatedUnion('type', [
  z.object({ ...base, type: z.literal('TEXT'), body: text }),
  z.object({ ...base, type: z.literal('IMAGE'), mediaId: z.uuid() }),
  z.object({
    ...base,
    type: z.literal('POST'),
    refId: z.uuid(),
    body: text.optional(),
  }),
  z.object({
    ...base,
    type: z.literal('STORY_REPLY'),
    refId: z.uuid(),
    body: text,
  }),
]);
const readSchema = z.object({
  ...acting,
  conversationId: z.uuid(),
  at: z.iso.datetime(),
});
const typingSchema = z.object({ ...acting, conversationId: z.uuid() });

/** Same error codes as the HTTP routes. */
const answer = async <T>(ack: Ack<T> | undefined, run: () => Promise<T>) => {
  try {
    const data = await run();
    if (typeof ack === 'function') ack({ ok: true, data });
  } catch (err) {
    const known = toAppError(err);
    if (!known) logger.error({ err }, 'socket event failed');
    const { code, message, details } = known ?? {
      code: 'INTERNAL_ERROR',
      message: 'Something went wrong',
      details: undefined,
    };
    if (typeof ack === 'function')
      ack({ ok: false, error: { code, message, details } });
  }
};

/** The profile is checked for every event, as for every request. */
export const listenToChat = (socket: ChatSocket, userId: string) => {
  socket.on('message:send', (payload, ack) =>
    answer(ack, async () => {
      const { profileId, ...message } = sendSchema.parse(payload);
      return ChatService.send(
        await loadActor(userId, profileId, true),
        message,
      );
    }),
  );
  socket.on('message:read', (payload, ack) =>
    answer(ack, async () => {
      const { profileId, conversationId, at } = readSchema.parse(payload);
      await ChatService.markRead(
        await loadActor(userId, profileId),
        conversationId,
        new Date(at),
      );
      return null;
    }),
  );
  for (const [event, on] of [
    ['typing:start', true],
    ['typing:stop', false],
  ] as const) {
    socket.on(event, payload =>
      answer(undefined, async () => {
        const { profileId, conversationId } = typingSchema.parse(payload);
        await ChatService.typing(
          await loadActor(userId, profileId),
          conversationId,
          on,
        );
      }),
    );
  }
};
