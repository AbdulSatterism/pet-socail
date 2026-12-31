import { Prisma, prisma, type Visibility } from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  likeText,
  timeCursor,
} from '@/util/paging';
import { redis } from '@/util/redis';
import { getSetting } from '@/util/settings';
import AppError from '../../errors/AppError';
import type { Actor } from '../../middlewares/actAs';
import { useLimit } from '../../middlewares/rateLimit';
import { MediaService } from '../media/media.service';
import { notify, notifyMentions } from '../notifications/notify';
import { toSummaries, withOwnerName } from '../profiles/publicProfile';
import { visibilityFilter } from '../profiles/visibility';
import { syncTags } from './hashtags';
import { toPosts, withPost } from './postShape';
import { visiblePosts } from './visiblePosts';

export type PostInput = {
  /** Made by the app, so sending again after a lost answer cannot post twice. */
  id: string;
  caption?: string;
  visibility: Visibility;
  mediaIds: string[];
};
export type PostChanges = {
  caption?: string | null;
  visibility?: Visibility;
  commentsLocked?: boolean;
};
export type ReelInput = {
  /** Made by the app, so sending again after a lost answer cannot post twice. */
  id: string;
  caption?: string;
  visibility: Visibility;
  videoId: string;
};

const notFound = () => new AppError(404, 'Post not found');

const visible = async (actor: Actor, id: string) => {
  const post = await prisma.post.findFirst({
    where: { AND: [{ id }, visiblePosts(actor)] },
    ...withPost,
  });
  if (!post) throw notFound();
  return post;
};

const get = async (actor: Actor, id: string) =>
  (await toPosts(actor, [await visible(actor, id)]))[0]!;

const create = async (
  actor: Actor,
  { id, caption, visibility, mediaIds }: PostInput,
) => {
  const known = await prisma.post.findUnique({ where: { id } });
  if (known) {
    if (known.authorId !== actor.profile.id)
      throw new AppError(409, 'This id is taken');
    return get(actor, id);
  }
  await useLimit(
    'post',
    actor.userId,
    await getSetting('post.maxPerHour'),
    3600,
  );
  try {
    await prisma.$transaction(async tx => {
      await tx.post.create({
        data: {
          id,
          authorId: actor.profile.id,
          caption,
          visibility,
          status: 'ACTIVE',
          publishedAt: new Date(),
        },
      });
      await MediaService.attach(tx, actor.userId, mediaIds, { postId: id });
      await syncTags(tx, id, caption);
      await tx.profile.update({
        where: { id: actor.profile.id },
        data: { postCount: { increment: 1 } },
      });
    });
  } catch (err) {
    // The same post arrived twice at one moment; the other request made it.
    const twice =
      err instanceof Prisma.PrismaClientKnownRequestError &&
      err.code === 'P2002';
    if (!twice) throw err;
    return get(actor, id);
  }
  await notifyMentions(caption, actor.profile.id, id);
  return get(actor, id);
};

/** The author's own copy of one of their posts, published or still processing. */
const getOwn = async (actor: Actor, id: string) => {
  const post = await prisma.post.findFirst({
    where: { id, authorId: actor.profile.id, status: { in: ['ACTIVE', 'PROCESSING'] } },
    ...withPost,
  });
  if (!post) throw notFound();
  return (await toPosts(actor, [post]))[0]!;
};

/**
 * A reel is a post with one video. It stays PROCESSING until the video is ready, then
 * goes live. The same id again returns the same reel.
 */
const createReel = async (
  actor: Actor,
  { id, caption, visibility, videoId }: ReelInput,
) => {
  const known = await prisma.post.findUnique({ where: { id } });
  if (known) {
    if (known.authorId !== actor.profile.id)
      throw new AppError(409, 'This id is taken');
    return getOwn(actor, id);
  }
  await useLimit(
    'reel',
    actor.userId,
    await getSetting('reel.maxPerDay'),
    86_400,
  );
  try {
    await prisma.$transaction(async tx => {
      await tx.post.create({
        data: {
          id,
          authorId: actor.profile.id,
          kind: 'REEL',
          caption,
          visibility,
          status: 'PROCESSING',
        },
      });
      await MediaService.attachVideo(tx, actor.userId, videoId, id);
    });
  } catch (err) {
    const twice =
      err instanceof Prisma.PrismaClientKnownRequestError &&
      err.code === 'P2002';
    if (!twice) throw err;
    return getOwn(actor, id);
  }
  // If the video is already processed, the reel goes live at once; otherwise the
  // media job does it when the video is ready.
  await publishMediaReady(videoId);
  return getOwn(actor, id);
};

/**
 * Turns a PROCESSING post into a live one once its media is ready: counts it, syncs tags
 * and notifies mentions. Only acts on the PROCESSING -> ACTIVE step, so it is safe to call
 * from both the create path and the media job, and to call twice.
 */
const publishMediaReady = async (mediaId: string) => {
  const media = await prisma.media.findUnique({
    where: { id: mediaId },
    select: { status: true, postId: true },
  });
  if (!media?.postId || media.status !== 'READY') return;
  const postId = media.postId;
  const published = await prisma.$transaction(async tx => {
    const { count } = await tx.post.updateMany({
      where: { id: postId, status: 'PROCESSING' },
      data: { status: 'ACTIVE', publishedAt: new Date() },
    });
    if (!count) return null;
    const post = await tx.post.findUnique({ where: { id: postId } });
    if (!post) return null;
    await syncTags(tx, postId, post.caption);
    await tx.profile.update({
      where: { id: post.authorId },
      data: { postCount: { increment: 1 } },
    });
    return post;
  });
  if (published)
    await notifyMentions(published.caption, published.authorId, postId);
};

const own = async (actor: Actor, id: string) => {
  const post = await visible(actor, id);
  if (post.authorId !== actor.profile.id) {
    throw new AppError(403, 'Only the author can do this', 'NOT_AUTHOR');
  }
  return post;
};

const update = async (actor: Actor, id: string, changes: PostChanges) => {
  const post = await own(actor, id);
  if (changes.caption === null && !post.media.length) {
    throw new AppError(400, 'A post needs a text or a picture', 'POST_EMPTY');
  }
  await prisma.$transaction(async tx => {
    const textChanged =
      changes.caption !== undefined && changes.caption !== post.caption;
    await tx.post.update({
      where: { id },
      data: { ...changes, ...(textChanged && { editedAt: new Date() }) },
    });
    if (textChanged) await syncTags(tx, id, changes.caption);
  });
  return get(actor, id);
};

/** Out of every list at once. The nightly job removes it for good later. */
const remove = async (actor: Actor, id: string) => {
  // Normal path: an ACTIVE post the actor may see. Keeps 403 vs 404 right.
  let post = await prisma.post.findFirst({
    where: { AND: [{ id }, visiblePosts(actor)] },
  });
  if (post) {
    if (post.authorId !== actor.profile.id)
      throw new AppError(403, 'Only the author can do this', 'NOT_AUTHOR');
  } else {
    // Or the author's own reel that is still processing (invisible to everyone else).
    post = await prisma.post.findFirst({
      where: { id, authorId: actor.profile.id, status: 'PROCESSING' },
    });
    if (!post) throw notFound();
  }
  await prisma.$transaction(async tx => {
    const { count } = await tx.post.updateMany({
      where: { id, status: { in: ['ACTIVE', 'PROCESSING'] } },
      data: { status: 'DELETED', deletedAt: new Date() },
    });
    if (!count) return;
    await syncTags(tx, id, null);
    // A processing post was never counted, so only an active one is taken off.
    if (post.status === 'ACTIVE')
      await tx.profile.update({
        where: { id: actor.profile.id },
        data: { postCount: { decrement: 1 } },
      });
  });
};

/** Counters move only when a row really appears or goes, so repeats are harmless. */
const setPaw = async (actor: Actor, postId: string, on: boolean) => {
  const post = await visible(actor, postId);
  const row = { postId, profileId: actor.profile.id };
  const changed = await prisma.$transaction(async tx => {
    const { count } = on
      ? await tx.postReaction.createMany({ data: row, skipDuplicates: true })
      : await tx.postReaction.deleteMany({ where: row });
    if (count) {
      await tx.post.update({
        where: { id: postId },
        data: { reactionCount: { increment: on ? 1 : -1 } },
      });
    }
    return count > 0;
  });
  if (changed && on) {
    await notify({
      type: 'POST_REACTION',
      toProfileId: post.authorId,
      actorId: actor.profile.id,
      entityType: 'POST',
      entityId: postId,
      group: `paw:${postId}`,
    });
  }
  return get(actor, postId);
};

const setSaved = async (actor: Actor, postId: string, on: boolean) => {
  await visible(actor, postId);
  const row = { postId, profileId: actor.profile.id };
  await prisma.$transaction(async tx => {
    const { count } = on
      ? await tx.savedPost.createMany({ data: row, skipDuplicates: true })
      : await tx.savedPost.deleteMany({ where: row });
    if (count) {
      await tx.post.update({
        where: { id: postId },
        data: { saveCount: { increment: on ? 1 : -1 } },
      });
    }
  });
  return get(actor, postId);
};

const listPaws = async (
  actor: Actor,
  postId: string,
  { cursor, limit }: CursorQuery,
) => {
  await visible(actor, postId);
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.postReaction.findMany({
    where: {
      postId,
      profile: {
        OR: [visibilityFilter(actor.userId), { ownerId: actor.userId }],
      },
      ...(after && {
        AND: {
          OR: [
            { createdAt: { lt: after[0] } },
            { createdAt: after[0], profileId: { lt: after[1] } },
          ],
        },
      }),
    },
    include: { profile: withOwnerName },
    orderBy: [{ createdAt: 'desc' }, { profileId: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, r =>
    encodeCursor([r.createdAt.toISOString(), r.profileId]),
  );
  return {
    items: await toSummaries(
      actor,
      page.map(r => r.profile),
    ),
    meta,
  };
};

/** Newest first, always through `visiblePosts`. */
const listWhere = async (
  actor: Actor,
  where: Prisma.PostWhereInput,
  { cursor, limit }: CursorQuery,
) => {
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.post.findMany({
    where: {
      AND: [
        visiblePosts(actor),
        where,
        after
          ? {
              OR: [
                { publishedAt: { lt: after[0] } },
                { publishedAt: after[0], id: { lt: after[1] } },
              ],
            }
          : {},
      ],
    },
    ...withPost,
    orderBy: [{ publishedAt: 'desc' }, { id: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, p =>
    encodeCursor([(p.publishedAt ?? p.createdAt).toISOString(), p.id]),
  );
  return { items: await toPosts(actor, page), meta };
};

const listByProfile = (actor: Actor, authorId: string, query: CursorQuery) =>
  listWhere(actor, { authorId, kind: 'POST' }, query);

/**
 * A profile's reels, newest first. On the author's own profile the list also holds reels
 * that are still processing or failed, so they can watch progress or retry.
 */
const listReelsByProfile = async (
  actor: Actor,
  authorId: string,
  { cursor, limit }: CursorQuery,
) => {
  if (authorId !== actor.profile.id)
    return listWhere(actor, { authorId, kind: 'REEL' }, { cursor, limit });

  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.post.findMany({
    where: {
      authorId,
      kind: 'REEL',
      status: { in: ['ACTIVE', 'PROCESSING'] },
      ...(after && {
        OR: [
          { createdAt: { lt: after[0] } },
          { createdAt: after[0], id: { lt: after[1] } },
        ],
      }),
    },
    ...withPost,
    orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, p =>
    encodeCursor([p.createdAt.toISOString(), p.id]),
  );
  return { items: await toPosts(actor, page), meta };
};

/** Counts one view of a reel: once per viewer in a window, and never the author's own. */
const recordView = async (actor: Actor, postId: string) => {
  const post = await visible(actor, postId);
  if (post.authorId === actor.profile.id) return get(actor, postId);
  const windowHours = await getSetting('reel.viewWindowHours');
  const fresh = await redis.set(
    `reelview:${postId}:${actor.profile.id}`,
    '1',
    'EX',
    Math.round(windowHours * 3600),
    'NX',
  );
  if (fresh === 'OK')
    await prisma.post.update({
      where: { id: postId },
      data: { viewCount: { increment: 1 } },
    });
  return get(actor, postId);
};

const listByTag = (actor: Actor, tag: string, query: CursorQuery) =>
  listWhere(
    actor,
    { hashtags: { some: { hashtag: { tag: tag.toLowerCase() } } } },
    query,
  );

const search = (actor: Actor, q: string, query: CursorQuery) =>
  listWhere(
    actor,
    { caption: { contains: likeText(q), mode: 'insensitive' } },
    query,
  );

/** In the order they were saved. A post that became invisible is left out. */
const listSaved = async (actor: Actor, { cursor, limit }: CursorQuery) => {
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.savedPost.findMany({
    where: {
      profileId: actor.profile.id,
      post: visiblePosts(actor),
      ...(after && {
        OR: [
          { createdAt: { lt: after[0] } },
          { createdAt: after[0], postId: { lt: after[1] } },
        ],
      }),
    },
    include: { post: withPost },
    orderBy: [{ createdAt: 'desc' }, { postId: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, r =>
    encodeCursor([r.createdAt.toISOString(), r.postId]),
  );
  return {
    items: await toPosts(
      actor,
      page.map(r => r.post),
    ),
    meta,
  };
};

export const PostsService = {
  create,
  createReel,
  publishMediaReady,
  get,
  getOwn,
  listByProfile,
  listReelsByProfile,
  listByTag,
  listPaws,
  listSaved,
  recordView,
  remove,
  search,
  setPaw,
  setSaved,
  update,
  visible,
};
