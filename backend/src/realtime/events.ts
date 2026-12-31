import type { ChatMessage } from '@/app/modules/chat/chatShape';

export type SystemPong = {
  requestId: string;
  requestedAt: string;
  processedAt: string;
};

/** `profileId` says which own pet or page the event is for. */
export type ServerToClientEvents = {
  'system:pong': (payload: SystemPong) => void;
  'message:new': (payload: {
    profileId: string;
    message: ChatMessage;
    /** For the banner of an open app. Missing for own messages and muted chats. */
    banner?: { title: string; body: string };
  }) => void;
  /** The other side has read everything up to `at`. */
  'message:read': (payload: {
    profileId: string;
    conversationId: string;
    at: string;
  }) => void;
  typing: (payload: {
    profileId: string;
    conversationId: string;
    on: boolean;
  }) => void;
  presence: (payload: { profileIds: string[]; online: boolean }) => void;
  /** Something changed that the badges or the notification list show. */
  counters: () => void;
};

export type Ack<T> = (
  reply:
    | { ok: true; data: T }
    | {
        ok: false;
        error: { code: string; message: string; details?: unknown };
      },
) => void;

/** Payloads are checked with zod; a client can send anything. */
export type ClientToServerEvents = {
  'message:send': (payload: unknown, ack: Ack<ChatMessage>) => void;
  'message:read': (payload: unknown, ack?: Ack<null>) => void;
  'typing:start': (payload: unknown) => void;
  'typing:stop': (payload: unknown) => void;
};

export const SYSTEM_ROOM = 'system';
export const userRoom = (userId: string) => `user:${userId}`;
