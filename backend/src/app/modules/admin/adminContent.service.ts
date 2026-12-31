import {
  type ContentStatus,
  type Media,
  type Prisma,
  prisma,
  type Profile,
} from '@/util/db';
import { likeText } from '@/util/paging';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { notify } from '../notifications/notify';
import { recountComments } from '../social/counters';
import { setHidden } from './adminProfiles.service';
import { type AdminActor, audit } from './audit';

export type ContentType = 'POST' | 'COMMENT' | 'STORY';
/** How the admin UI groups content; a reel is a post with a video. */
export type ListType = ContentType | 'REEL';
/** Everything that can be hidden. */
export type HideTarget = ContentType | 'PROFILE' | 'MESSAGE';

/** Reels and posts are both Post rows, moderated and reported as POST. */
const dbTarget = (type: ListType): ContentType =>
  type === 'REEL' ? 'POST' : type;

const owned = {
  include: {
    owner: { select: { id: true, email: true, fullName: true, status: true } },
  },
} as const;
type Owned = Profile & {
  owner: {
    id: string;
    email: string;
    fullName: string | null;
    status: Prisma.UserModel['status'];
  };
};

const toPreview = (
  author: Owned,
  text: string | null,
  hidden: boolean,
  media: Media[] = [],
) => ({
  profileId: author.id,
  name: author.name,
  handle: author.handle,
  avatarUrl: fileUrl(author.avatarKey),
  text,
  pictures: media.map(m => ({
    type: m.type,
    url: fileUrl(m.key)!,
    thumbUrl: fileUrl(m.thumbKey ?? m.key)!,
  })),
  hidden,
  owner: author.owner,
});
export type Preview = ReturnType<typeof toPreview>;

const media = { orderBy: { position: 'asc' } } as const;

/** What a moderator needs to see, for any reported thing. Missing ones were deleted. */
export const previewsOf = async (
  targets: { target: string; targetId: string }[],
) => {
  const ids = (target: string) => ({
    in: targets.filter(t => t.target === target).map(t => t.targetId),
  });
  const [profiles, posts, comments, stories, messages] = await Promise.all([
    prisma.profile.findMany({ where: { id: ids('PROFILE') }, ...owned }),
    prisma.post.findMany({
      where: { id: ids('POST') },
      include: { author: owned, media },
    }),
    prisma.comment.findMany({
      where: { id: ids('COMMENT') },
      include: { author: owned },
    }),
    prisma.story.findMany({
      where: { id: ids('STORY') },
      include: { author: owned, media },
    }),
    // Moderators see only the reported message, never the rest of the chat.
    prisma.message.findMany({
      where: { id: ids('MESSAGE') },
      include: { sender: owned, media },
    }),
  ]);
  return new Map<string, Preview>([
    ...profiles.map(
      p => [p.id, toPreview(p, p.bio, Boolean(p.hiddenAt))] as const,
    ),
    ...[...posts, ...stories].map(
      c =>
        [
          c.id,
          toPreview(c.author, c.caption, c.status === 'HIDDEN', c.media),
        ] as const,
    ),
    ...messages.map(
      m =>
        [
          m.id,
          toPreview(m.sender, m.body, Boolean(m.deletedAt), m.media),
        ] as const,
    ),
    ...comments.map(
      c => [c.id, toPreview(c.author, c.body, c.status === 'HIDDEN')] as const,
    ),
  ]);
};

type ListQuery = {
  type: ListType;
  status: Exclude<ContentStatus, 'PROCESSING'>;
  q?: string;
  page: number;
  pageSize: number;
};

const list = async ({ type, status, q, page, pageSize }: ListQuery) => {
  const text = q && ({ contains: likeText(q), mode: 'insensitive' } as const);
  const author = q && {
    author: {
      OR: [
        { name: text || undefined },
        { handle: q.replace(/^@/, '').toLowerCase() },
      ],
    },
  };
  const paging = {
    orderBy: [{ createdAt: 'desc' }, { id: 'desc' }] as {
      createdAt?: 'desc';
      id?: 'desc';
    }[],
    skip: (page - 1) * pageSize,
    take: pageSize,
    select: { id: true, createdAt: true, status: true },
  };
  const captioned = { status, ...(q && { OR: [{ caption: text }, author!] }) };
  const said = { status, ...(q && { OR: [{ body: text }, author!] }) };
  const posted = {
    ...captioned,
    kind: type === 'REEL' ? ('REEL' as const) : ('POST' as const),
  };
  const [total, rows] =
    type === 'POST' || type === 'REEL'
      ? await Promise.all([
          prisma.post.count({ where: posted as Prisma.PostWhereInput }),
          prisma.post.findMany({
            where: posted as Prisma.PostWhereInput,
            ...paging,
          }),
        ])
      : type === 'STORY'
        ? await Promise.all([
            prisma.story.count({ where: captioned as Prisma.StoryWhereInput }),
            prisma.story.findMany({
              where: captioned as Prisma.StoryWhereInput,
              ...paging,
            }),
          ])
        : await Promise.all([
            prisma.comment.count({ where: said as Prisma.CommentWhereInput }),
            prisma.comment.findMany({
              where: said as Prisma.CommentWhereInput,
              ...paging,
            }),
          ]);
  const previews = await previewsOf(
    rows.map(r => ({ target: dbTarget(type), targetId: r.id })),
  );
  return {
    items: rows.map(r => ({
      id: r.id,
      type,
      status: r.status,
      createdAt: r.createdAt.toISOString(),
      preview: previews.get(r.id)!,
    })),
    meta: { page, pageSize, total },
  };
};

const find = (type: ListType, id: string) => {
  const query = { where: { id } };
  const dt = dbTarget(type);
  return dt === 'POST'
    ? prisma.post.findUnique(query)
    : dt === 'STORY'
      ? prisma.story.findUnique(query)
      : prisma.comment.findUnique(query);
};

const get = async (type: ListType, id: string) => {
  const row = await find(type, id);
  if (!row) throw new AppError(404, 'Not found');
  const target = dbTarget(type);
  const [previews, reports, history] = await Promise.all([
    previewsOf([{ target, targetId: id }]),
    prisma.report.findMany({
      where: { target, targetId: id },
      orderBy: { createdAt: 'desc' },
      take: 50,
    }),
    prisma.moderationAction.findMany({
      where: { target, targetId: id },
      include: { admin: { select: { name: true } } },
      orderBy: { createdAt: 'desc' },
      take: 50,
    }),
  ]);
  return {
    id,
    type,
    status: row.status,
    createdAt: row.createdAt.toISOString(),
    preview: previews.get(id)!,
    postId: 'postId' in row ? row.postId : null,
    expiresAt: 'expiresAt' in row ? row.expiresAt.toISOString() : null,
    visibility: 'visibility' in row ? row.visibility : null,
    pawCount: 'reactionCount' in row ? row.reactionCount : null,
    commentCount: 'commentCount' in row ? row.commentCount : null,
    reports: reports.map(r => ({
      id: r.id,
      reason: r.reason,
      details: r.details,
      status: r.status,
      createdAt: r.createdAt.toISOString(),
    })),
    history: history.map(h => ({
      id: h.id,
      action: h.action,
      reason: h.reason,
      createdAt: h.createdAt.toISOString(),
      adminName: h.admin.name,
    })),
  };
};

const setMessageHidden = async (
  tx: Prisma.TransactionClient,
  id: string,
  actor: AdminActor,
  hide: boolean,
  reason: string,
) => {
  const { count } = await tx.message.updateMany({
    where: { id, deletedAt: hide ? null : { not: null } },
    data: { deletedAt: hide ? new Date() : null },
  });
  if (!count)
    throw new AppError(409, 'This has changed already', 'WRONG_STATUS');
  const { sender } = await tx.message.findUniqueOrThrow({
    where: { id },
    include: { sender: true },
  });
  const action = hide ? 'HIDE' : 'RESTORE';
  const target = 'MESSAGE';
  await tx.moderationAction.create({
    data: {
      adminId: actor.id,
      userId: sender.ownerId,
      target,
      targetId: id,
      action,
      reason,
    },
  });
  await audit(tx, actor, {
    action: `MESSAGE_${action}`,
    target,
    targetId: id,
    before: { hidden: !hide },
    after: { hidden: hide, reason },
  });
};

/** The reason is for staff, so the author learns only what happened. */
export const tellAuthor = (target: HideTarget, id: string, profileId: string) =>
  notify({
    type: 'MODERATION',
    toProfileId: profileId,
    title: 'A decision of our moderators',
    body: `Your ${target.toLowerCase()} was hidden because it breaks our rules.`,
    group: `moderation:${id}`,
  });

/** Hides something from everyone, or shows it again. Counters follow. */
export const setTargetHidden = async (
  tx: Prisma.TransactionClient,
  target: HideTarget,
  id: string,
  actor: AdminActor,
  hide: boolean,
  reason: string,
) => {
  if (target === 'PROFILE') return setHidden(tx, id, actor, hide, reason);
  if (target === 'MESSAGE')
    return setMessageHidden(tx, id, actor, hide, reason);

  const change = {
    where: { id, status: hide ? ('ACTIVE' as const) : ('HIDDEN' as const) },
    data: { status: hide ? ('HIDDEN' as const) : ('ACTIVE' as const) },
  };
  const { count } =
    target === 'POST'
      ? await tx.post.updateMany(change)
      : target === 'STORY'
        ? await tx.story.updateMany(change)
        : await tx.comment.updateMany(change);
  if (!count)
    throw new AppError(409, 'This has changed already', 'WRONG_STATUS');

  let authorId: string;
  if (target === 'POST') {
    ({ authorId } = await tx.post.findUniqueOrThrow({ where: { id } }));
    await tx.profile.update({
      where: { id: authorId },
      data: { postCount: { increment: hide ? -1 : 1 } },
    });
  } else if (target === 'COMMENT') {
    const comment = await tx.comment.findUniqueOrThrow({ where: { id } });
    authorId = comment.authorId;
    await recountComments(tx, comment.postId, comment.parentId);
  } else ({ authorId } = await tx.story.findUniqueOrThrow({ where: { id } }));

  const { ownerId } = await tx.profile.findUniqueOrThrow({
    where: { id: authorId },
  });
  const action = hide ? 'HIDE' : 'RESTORE';
  await tx.moderationAction.create({
    data: {
      adminId: actor.id,
      userId: ownerId,
      target,
      targetId: id,
      action,
      reason,
    },
  });
  await audit(tx, actor, {
    action: `${target}_${action}`,
    target,
    targetId: id,
    before: { hidden: !hide },
    after: { hidden: hide, reason },
  });
};

const changeHidden = async (
  type: ListType,
  id: string,
  actor: AdminActor,
  hide: boolean,
  reason: string,
) => {
  const target = dbTarget(type);
  await prisma.$transaction(tx =>
    setTargetHidden(tx, target, id, actor, hide, reason),
  );
  const item = await get(type, id);
  if (hide) await tellAuthor(target, id, item.preview.profileId);
  return item;
};

export const AdminContentService = { changeHidden, get, list };
