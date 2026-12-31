import type { Readable } from 'node:stream';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { mediaQueue } from '@/queues';
import { type Media, type MediaType, type Prisma, prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { fileUrl, storage, TooLargeError } from '@/util/storage';
import AppError from '../../errors/AppError';
import { coverKey, VIDEO_MAX_BYTES } from './videoLimits';

export const IMAGE_MAX_BYTES = 10 * 1024 * 1024;

export const maxBytesFor = (type: MediaType) =>
  type === 'VIDEO' ? VIDEO_MAX_BYTES : IMAGE_MAX_BYTES;

export const toMedia = (media: Media) => ({
  id: media.id,
  type: media.type,
  status: media.status,
  url: media.status === 'READY' ? fileUrl(media.playbackKey ?? media.key) : null,
  thumbUrl: media.status === 'READY' ? fileUrl(media.thumbKey) : null,
  width: media.width,
  height: media.height,
  durationMs: media.durationMs,
});

const own = async (userId: string, id: string) => {
  const media = await prisma.media.findFirst({
    where: { id, uploaderId: userId },
  });
  if (!media) throw new AppError(404, 'Upload not found');
  return media;
};

/** Reserves an upload and returns a short-lived address for the bytes. */
const presign = async (userId: string, type: MediaType, sizeBytes: number) => {
  if (sizeBytes > maxBytesFor(type))
    throw new AppError(400, 'The file is larger than allowed', 'FILE_TOO_LARGE');
  const { id } = await prisma.media.create({
    data: {
      uploaderId: userId,
      type,
      key: `raw/${crypto.randomUUID()}`,
      sizeBytes,
    },
  });
  const token = jwtHelper.createToken(
    { purpose: 'upload', media: id },
    config.jwt.access_secret,
    '15m',
  );
  return {
    id,
    uploadUrl: `/api/v1/media/${id}/upload?token=${token}`,
    method: 'PUT' as const,
  };
};

/**
 * Local driver only: with S3 the app sends the bytes straight to the bucket. The source is
 * streamed to disk, so a 100 MB video never sits whole in memory, and it is cut off at the
 * limit for its type.
 */
const receive = async (id: string, token: string, source: Readable) => {
  let allowed = false;
  try {
    const claims = jwtHelper.verifyToken(token, config.jwt.access_secret);
    allowed = claims.purpose === 'upload' && claims.media === id;
  } catch {
    // handled below
  }
  if (!allowed)
    throw new AppError(
      403,
      'This upload address no longer works',
      'UPLOAD_EXPIRED',
    );

  const media = await prisma.media.findUnique({ where: { id } });
  if (media?.status !== 'UPLOADING')
    throw new AppError(409, 'This file was already sent');

  try {
    const bytes = await storage.putStream(
      'private',
      media.key,
      source,
      maxBytesFor(media.type),
    );
    if (!bytes) {
      await storage.remove('private', media.key);
      throw new AppError(400, 'The file is empty');
    }
  } catch (err) {
    if (err instanceof TooLargeError)
      throw new AppError(413, 'The file is larger than allowed', 'FILE_TOO_LARGE');
    throw err;
  }
};

const complete = async (userId: string, id: string, coverMs?: number) => {
  const media = await own(userId, id);
  if (media.status !== 'UPLOADING') return toMedia(media);
  await storage.get('private', media.key).catch(() => {
    throw new AppError(409, 'Send the file first', 'UPLOAD_MISSING');
  });
  const updated = await prisma.media.update({
    where: { id },
    data: { status: 'PROCESSING' },
  });
  if (media.type === 'VIDEO' && coverMs !== undefined)
    await redis.set(coverKey(id), Math.round(coverMs), 'EX', 2 * 24 * 3600);
  // The job id stops a repeated call from processing twice.
  const name = media.type === 'VIDEO' ? 'video' : 'image';
  await mediaQueue.add(name, { mediaId: id }, { jobId: `${name}-${id}` });
  return toMedia(updated);
};

/** Processes a failed upload again. The raw bytes are kept on failure for exactly this. */
const reprocess = async (media: Media) => {
  if (media.status !== 'FAILED')
    throw new AppError(409, 'Only a failed upload can be retried', 'NOT_FAILED');
  await storage.get('private', media.key).catch(() => {
    throw new AppError(
      409,
      'This upload is no longer available; send the file again',
      'UPLOAD_GONE',
    );
  });
  const updated = await prisma.media.update({
    where: { id: media.id },
    data: { status: 'PROCESSING' },
  });
  const name = media.type === 'VIDEO' ? 'video' : 'image';
  // A fresh job id, so a retry is not blocked by the finished failed job.
  await mediaQueue.add(
    name,
    { mediaId: media.id },
    { jobId: `${name}-${media.id}-${Date.now()}` },
  );
  return toMedia(updated);
};

const retry = (userId: string, id: string) =>
  own(userId, id).then(reprocess);

/** A moderator retries any failed upload, whoever owns it. */
const adminRetry = async (id: string) => {
  const media = await prisma.media.findUnique({ where: { id } });
  if (!media) throw new AppError(404, 'Upload not found');
  return reprocess(media);
};

/** Key of a finished picture owned by this user, for use as an avatar. */
const avatarKey = async (userId: string, id: string) => {
  const media = await own(userId, id);
  if (media.status !== 'READY' || !media.thumbKey) {
    throw new AppError(409, 'The picture is not ready yet', 'MEDIA_NOT_READY');
  }
  return media.thumbKey;
};

/** Gives finished pictures of this user to one post, story or message, in the given order. */
const attach = async (
  tx: Prisma.TransactionClient,
  userId: string,
  ids: string[],
  parent: { postId: string } | { storyId: string } | { messageId: string },
) => {
  for (const [position, id] of ids.entries()) {
    const { count } = await tx.media.updateMany({
      where: {
        id,
        uploaderId: userId,
        type: 'IMAGE',
        status: 'READY',
        postId: null,
        storyId: null,
        listingId: null,
        eventId: null,
        messageId: null,
      },
      data: { ...parent, position },
    });
    if (!count) {
      throw new AppError(
        409,
        'A picture is not ready or already used',
        'MEDIA_NOT_READY',
      );
    }
  }
};

/**
 * Gives one video of this user to a reel. The video may still be processing: the reel
 * stays PROCESSING and goes live when the video is ready.
 */
const attachVideo = async (
  tx: Prisma.TransactionClient,
  userId: string,
  id: string,
  postId: string,
) => {
  const { count } = await tx.media.updateMany({
    where: {
      id,
      uploaderId: userId,
      type: 'VIDEO',
      status: { in: ['PROCESSING', 'READY', 'FAILED'] },
      postId: null,
      storyId: null,
      listingId: null,
      eventId: null,
      messageId: null,
    },
    data: { postId, position: 0 },
  });
  if (!count)
    throw new AppError(
      409,
      'The video is not yours or already used',
      'MEDIA_NOT_READY',
    );
};

/** Removes the rows with all their files. A file that is gone already is fine. */
const destroy = async (media: Media[]) => {
  for (const { id, key, thumbKey, playbackKey } of media) {
    await storage.remove('private', key);
    await storage.remove('public', key);
    if (thumbKey) await storage.remove('public', thumbKey);
    if (playbackKey) await storage.remove('public', playbackKey);
    await prisma.media.deleteMany({ where: { id } });
  }
};

export const MediaService = {
  attach,
  attachVideo,
  destroy,
  adminRetry,
  avatarKey,
  complete,
  retry,
  get: async (userId: string, id: string) => toMedia(await own(userId, id)),
  presign,
  receive,
};
