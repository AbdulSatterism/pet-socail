import { Prisma, prisma, type Visibility } from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  likeText,
  timeCursor,
} from '@/util/paging';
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
  await own(actor, id);
  await prisma.$transaction(async tx => {
    const { count } = await tx.post.updateMany({
      where: { id, status: 'ACTIVE' },
      data: { status: 'DELETED', deletedAt: new Date() },
    });
    if (!count) return;
    await syncTags(tx, id, null);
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
  get,
  listByProfile,
  listByTag,
  listPaws,
  listSaved,
  remove,
  search,
  setPaw,
  setSaved,
  update,
  visible,
};
