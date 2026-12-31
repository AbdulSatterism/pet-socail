import { type Comment, Prisma, prisma } from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  timeCursor,
} from '@/util/paging';
import { getSetting } from '@/util/settings';
import AppError from '../../errors/AppError';
import type { Actor } from '../../middlewares/actAs';
import { useLimit } from '../../middlewares/rateLimit';
import { notify, notifyMentions } from '../notifications/notify';
import { PostsService } from '../posts/posts.service';
import { visiblePosts } from '../posts/visiblePosts';
import {
  toSummaries,
  withOwnerName,
  type WithOwner,
} from '../profiles/publicProfile';
import { visibilityFilter } from '../profiles/visibility';
import { recountComments } from '../social/counters';

type NewComment = { id: string; body: string; parentId?: string };
type FullComment = Comment & { author: WithOwner; post: { authorId: string } };

const full = {
  include: { author: withOwnerName, post: { select: { authorId: true } } },
} as const;

/** Comments whose author and post may be seen, and whose parent was not hidden. */
const visibleComments = (actor: Actor): Prisma.CommentWhereInput => ({
  status: 'ACTIVE',
  author: { OR: [visibilityFilter(actor.userId), { ownerId: actor.userId }] },
  post: visiblePosts(actor),
  OR: [{ parentId: null }, { parent: { status: 'ACTIVE' } }],
});

const toComments = async (actor: Actor, comments: FullComment[]) => {
  if (!comments.length) return [];
  const me = actor.profile.id;
  const authors = [
    ...new Map(comments.map(c => [c.authorId, c.author])).values(),
  ];
  const [paws, summaries] = await Promise.all([
    prisma.commentReaction.findMany({
      where: { profileId: me, commentId: { in: comments.map(c => c.id) } },
    }),
    toSummaries(actor, authors),
  ]);
  return comments.map(c => ({
    id: c.id,
    postId: c.postId,
    parentId: c.parentId,
    author: summaries.find(s => s.id === c.authorId)!,
    body: c.body,
    reactionCount: c.reactionCount,
    replyCount: c.replyCount,
    pawed: paws.some(p => p.commentId === c.id),
    /** The writer, and the author of the post, may delete it. */
    canDelete: c.authorId === me || c.post.authorId === me,
    createdAt: c.createdAt.toISOString(),
  }));
};

const visible = async (actor: Actor, id: string) => {
  const comment = await prisma.comment.findFirst({
    where: { AND: [{ id }, visibleComments(actor)] },
    ...full,
  });
  if (!comment) throw new AppError(404, 'Comment not found');
  return comment;
};
const get = async (actor: Actor, id: string) =>
  (await toComments(actor, [await visible(actor, id)]))[0]!;

const create = async (
  actor: Actor,
  postId: string,
  { id, body, parentId }: NewComment,
) => {
  const known = await prisma.comment.findUnique({ where: { id } });
  if (known) {
    if (known.authorId !== actor.profile.id)
      throw new AppError(409, 'This id is taken');
    return get(actor, id);
  }
  const post = await PostsService.visible(actor, postId);
  if (post.commentsLocked && post.authorId !== actor.profile.id) {
    throw new AppError(403, 'Comments are closed', 'COMMENTS_LOCKED');
  }
  const answered = parentId ? await visible(actor, parentId) : null;
  if (answered && answered.postId !== postId)
    throw new AppError(404, 'Comment not found');
  await useLimit(
    'comment',
    actor.userId,
    await getSetting('comment.maxPerHour'),
    3600,
  );

  // Replies have one level: a reply to a reply goes under the same comment.
  const parent = answered ? (answered.parentId ?? answered.id) : null;
  try {
    await prisma.$transaction(async tx => {
      await tx.comment.create({
        data: {
          id,
          postId,
          authorId: actor.profile.id,
          body,
          parentId: parent,
        },
      });
      await tx.post.update({
        where: { id: postId },
        data: { commentCount: { increment: 1 } },
      });
      if (parent) {
        await tx.comment.update({
          where: { id: parent },
          data: { replyCount: { increment: 1 } },
        });
      }
    });
  } catch (err) {
    const twice =
      err instanceof Prisma.PrismaClientKnownRequestError &&
      err.code === 'P2002';
    if (!twice) throw err;
    return get(actor, id);
  }
  const me = actor.profile.id;
  const about = {
    actorId: me,
    entityType: 'POST',
    entityId: postId,
    body: body.slice(0, 140),
  } as const;
  if (answered) {
    await notify({
      ...about,
      type: 'COMMENT_REPLY',
      toProfileId: answered.authorId,
      group: `reply:${answered.id}`,
    });
  }
  // An answer to the post's own author is told once, as an answer.
  if (answered?.authorId !== post.authorId) {
    await notify({
      ...about,
      type: 'COMMENT',
      toProfileId: post.authorId,
      group: `comment:${postId}`,
    });
  }
  await notifyMentions(body, me, postId, [
    post.authorId,
    ...(answered ? [answered.authorId] : []),
  ]);
  return get(actor, id);
};

/** Replies go with their comment. */
const remove = async (actor: Actor, id: string) => {
  const comment = await visible(actor, id);
  const me = actor.profile.id;
  if (comment.authorId !== me && comment.post.authorId !== me) {
    throw new AppError(403, 'Only the author can do this', 'NOT_AUTHOR');
  }
  await prisma.$transaction(async tx => {
    await tx.comment.deleteMany({ where: { id } });
    await recountComments(tx, comment.postId, comment.parentId);
  });
};

const setPaw = async (actor: Actor, commentId: string, on: boolean) => {
  await visible(actor, commentId);
  const row = { commentId, profileId: actor.profile.id };
  await prisma.$transaction(async tx => {
    const { count } = on
      ? await tx.commentReaction.createMany({ data: row, skipDuplicates: true })
      : await tx.commentReaction.deleteMany({ where: row });
    if (count) {
      await tx.comment.update({
        where: { id: commentId },
        data: { reactionCount: { increment: on ? 1 : -1 } },
      });
    }
  });
  return get(actor, commentId);
};

const page = async (
  actor: Actor,
  where: Prisma.CommentWhereInput,
  order: 'asc' | 'desc',
  { cursor, limit }: CursorQuery,
) => {
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const beyond = order === 'asc' ? 'gt' : 'lt';
  const rows = await prisma.comment.findMany({
    where: {
      AND: [
        visibleComments(actor),
        where,
        after
          ? {
              OR: [
                { createdAt: { [beyond]: after[0] } },
                { createdAt: after[0], id: { [beyond]: after[1] } },
              ],
            }
          : {},
      ],
    },
    ...full,
    orderBy: [{ createdAt: order }, { id: order }],
    take: limit + 1,
  });
  const cut = cutPage(rows, limit, c =>
    encodeCursor([c.createdAt.toISOString(), c.id]),
  );
  return { items: await toComments(actor, cut.page), meta: cut.meta };
};

const list = async (actor: Actor, postId: string, query: CursorQuery) => {
  await PostsService.visible(actor, postId);
  return page(actor, { postId, parentId: null }, 'desc', query);
};

const listReplies = async (actor: Actor, id: string, query: CursorQuery) => {
  await visible(actor, id);
  return page(actor, { parentId: id }, 'asc', query);
};

export const CommentsService = {
  create,
  list,
  listReplies,
  remove,
  setPaw,
  visible,
};
