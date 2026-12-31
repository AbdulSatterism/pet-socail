import { readFile, rm } from 'node:fs/promises';
import { UnrecoverableError } from 'bullmq';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { storage, tempFile } from '@/util/storage';
import { PostsService } from '../posts/posts.service';
import { extractCover, probeVideo, transcodeVideo } from './ffmpeg';
import { coverKey, VIDEO_MAX_DURATION_MS } from './videoLimits';

/**
 * Transcodes a raw upload to a 720p H.264 MP4 with a poster, drops every tag (EXIF, GPS),
 * then publishes any post that was waiting for it. A file that is not a usable video, or is
 * longer than 60 seconds, is marked FAILED with a reason the author can see. Safe to run twice.
 */
export const processVideo = async (mediaId: string) => {
  const media = await prisma.media.findUnique({ where: { id: mediaId } });
  if (media?.status !== 'PROCESSING' || media.type !== 'VIDEO') return;

  const outMp4 = await tempFile('.mp4');
  const outCover = await tempFile('.webp');
  const cleanTemp = () =>
    Promise.all([
      rm(outMp4, { force: true }),
      rm(outCover, { force: true }),
    ]).catch(() => {});

  try {
    const info = await storage.withLocalFile('private', media.key, async raw => {
      const probed = await probeVideo(raw);
      if (probed.durationMs > VIDEO_MAX_DURATION_MS + 500)
        throw new Error('the video is longer than 60 seconds');
      const atMs = Math.min(
        Math.max(0, Number(await redis.get(coverKey(mediaId))) || 1000),
        Math.max(0, probed.durationMs - 100),
      );
      await transcodeVideo(raw, outMp4, probed.hasAudio);
      await extractCover(raw, outCover, atMs);
      return probed;
    });

    const [mp4, cover] = await Promise.all([
      readFile(outMp4),
      readFile(outCover),
    ]);
    const rawKey = media.key;
    const key = `vid/${mediaId}/720.mp4`;
    const thumbKey = `vid/${mediaId}/cover.webp`;
    await storage.put('public', key, mp4);
    await storage.put('public', thumbKey, cover);
    // `key` points at the processed MP4, like an image's processed file, so the raw
    // upload leaves no dangling reference. `playbackKey` is the same file, for clarity.
    await prisma.media.update({
      where: { id: mediaId },
      data: {
        status: 'READY',
        key,
        playbackKey: key,
        thumbKey,
        width: info.width,
        height: info.height,
        durationMs: info.durationMs,
        sizeBytes: mp4.length,
      },
    });
    await storage.remove('private', rawKey);
    await redis.del(coverKey(mediaId));
  } catch (err) {
    await cleanTemp();
    // The raw bytes stay, so the author can ask to process it again. The nightly
    // cleanup removes a failed upload after a day.
    await prisma.media.update({
      where: { id: mediaId },
      data: { status: 'FAILED' },
    });
    // A broken or too-long file cannot be helped by the queue's own retries.
    throw new UnrecoverableError(
      `Not a usable video: ${(err as Error).message}`,
    );
  }
  await cleanTemp();
  // The post that was waiting for this video now goes live.
  await PostsService.publishMediaReady(mediaId);
};
