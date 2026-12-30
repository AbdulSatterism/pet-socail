export type SystemPong = {
  requestId: string;
  requestedAt: string;
  processedAt: string;
};

export type ServerToClientEvents = {
  'system:pong': (payload: SystemPong) => void;
};

export type ClientToServerEvents = Record<string, never>;

export const SYSTEM_ROOM = 'system';
export const userRoom = (userId: string) => `user:${userId}`;
