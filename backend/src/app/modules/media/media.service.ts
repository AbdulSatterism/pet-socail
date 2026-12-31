import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { mediaQueue } from '@/queues';
import { type Media, type Prisma, prisma } from '@/util/db';
import { fileUrl, storage } from '@/util/storage';
import AppError from '../../errors/AppError';

export const IMAGE_MAX_BYTES = 10 * 1024 * 1024;

export const toMedia = (media: Media) => ({
  id: media.id,
  status: media.status,
  url: media.status === 'READY' ? fileUrl(media.key) : null,
  thumbUrl: media.status === 'READY' ? fileUrl(media.thumbKey) : null,
  width: media.width,
  height: media.height,
});

const own = async (userId: string, id: string) => {
  const media = await prisma.media.findFirst({
    where: { id, uploaderId: userId },
  });
  if (!media) throw new AppError(404, 'Upload not found');
  return media;
};

/** Reserves an upload and returns a short-lived address for the bytes. */
const presign = async (userId: string, sizeBytes: number) => {
  const { id } = await prisma.media.create({
    data: {
      uploaderId: userId,
      type: 'IMAGE',
      key: `raw/${crypto.randomUUID()}`,
      sizeBytes,
    },
  });
  const token = jwtHelper.createToken(
    { purpose: 'upload', media: id },
    config.jwt.access_secret,
    '10m',
  );
  return {
    id,
    uploadUrl: `/api/v1/media/${id}/upload?token=${token}`,
    method: 'PUT' as const,
  };
};

/** Local driver only: with S3 the app sends the bytes straight to the bucket. */
const receive = async (id: string, token: string, body: unknown) => {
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
  if (!Buffer.isBuffer(body) || !body.length)
    throw new AppError(400, 'The file is empty');

  const media = await prisma.media.findUnique({ where: { id } });
  if (media?.status !== 'UPLOADING')
    throw new AppError(409, 'This file was already sent');
  await storage.put('private', media.key, body);
};

const complete = async (userId: string, id: string) => {
  const media = await own(userId, id);
  if (media.status !== 'UPLOADING') return toMedia(media);
  await storage.get('private', media.key).catch(() => {
    throw new AppError(409, 'Send the file first', 'UPLOAD_MISSING');
  });
  const updated = await prisma.media.update({
    where: { id },
    data: { status: 'PROCESSING' },
  });
  // The job id stops a repeated call from processing twice.
  await mediaQueue.add('image', { mediaId: id }, { jobId: `image-${id}` });
  return toMedia(updated);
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

/** Removes the rows with all their files. A file that is gone already is fine. */
const destroy = async (media: Media[]) => {
  for (const { id, key, thumbKey } of media) {
    await storage.remove('private', key);
    await storage.remove('public', key);
    if (thumbKey) await storage.remove('public', thumbKey);
    await prisma.media.deleteMany({ where: { id } });
  }
};

export const MediaService = {
  attach,
  destroy,
  avatarKey,
  complete,
  get: async (userId: string, id: string) => toMedia(await own(userId, id)),
  presign,
  receive,
};
