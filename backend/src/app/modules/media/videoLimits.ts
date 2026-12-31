/** Video limits and the key where a chosen cover time waits for the media job. */
export const VIDEO_MAX_BYTES = 100 * 1024 * 1024;
export const VIDEO_MAX_DURATION_MS = 60_000;
export const coverKey = (mediaId: string) => `reelcover:${mediaId}`;
