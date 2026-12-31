import { Prisma, prisma, type Media, type Story } from '@/util/db';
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
import { MediaService } from '../media/media.service';
import { toPicture } from '../posts/postShape';
import { closeAuthors, visibleStories } from '../posts/visiblePosts';
import {
  toSummaries,
  withOwnerName,
  type WithOwner,
} from '../profiles/publicProfile';
import { visibilityFilter } from '../profiles/visibility';

type FullStory = Story & {
  media: Media[];
  views: { reacted: boolean }[];
  _count: { views: number };
};
const MAX_AUTHORS = 50;

const include = (actor: Actor) =>
  ({
    media: true,
    views: { where: { viewerId: actor.profile.id }, select: { reacted: true } },
    _count: { select: { views: true } },
  }) as const;

const toStory = (actor: Actor, s: FullStory) => ({
  id: s.id,
  picture: toPicture(s.media[0]!),
  caption: s.caption,
  createdAt: s.createdAt.toISOString(),
  expiresAt: s.expiresAt.toISOString(),
  seen: s.views.length > 0,
  pawed: s.views.some(v => v.reacted),
  /** Only the author learns how many have seen it. */
  viewCount: s.authorId === actor.profile.id ? s._count.views : null,
});

const visible = async (actor: Actor, id: string) => {
  const story = await prisma.story.findFirst({
    where: { AND: [{ id }, visibleStories(actor)] },
    include: include(actor),
  });
  if (!story) throw new AppError(404, 'Story not found');
  return story;
};
const own = async (actor: Actor, id: string) => {
  const story = await visible(actor, id);
  if (story.authorId !== actor.profile.id) {
    throw new AppError(403, 'Only the author can do this', 'NOT_AUTHOR');
  }
  return story;
};

const create = async (
  actor: Actor,
  { id, mediaId, caption }: { id: string; mediaId: string; caption?: string },
) => {
  const known = await prisma.story.findUnique({ where: { id } });
  if (known && known.authorId !== actor.profile.id)
    throw new AppError(409, 'This id is taken');
  if (!known) {
    await useLimit(
      'story',
      actor.userId,
      await getSetting('story.maxPerDay'),
      24 * 3600,
    );
    const hours = await getSetting('story.hours');
    try {
      await prisma.$transaction(async tx => {
        await tx.story.create({
          data: {
            id,
            caption,
            authorId: actor.profile.id,
            status: 'ACTIVE',
            expiresAt: new Date(Date.now() + hours * 3_600_000),
          },
        });
        await MediaService.attach(tx, actor.userId, [mediaId], { storyId: id });
      });
    } catch (err) {
      const twice =
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002';
      if (!twice) throw err;
    }
  }
  return toStory(actor, await visible(actor, id));
};

/** One entry per author with all running stories, oldest first as they are played. */
const group = async (actor: Actor, authors: WithOwner[]) => {
  const stories = await prisma.story.findMany({
    where: {
      AND: [
        { authorId: { in: authors.map(a => a.id) } },
        visibleStories(actor),
      ],
    },
    include: include(actor),
    orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
  });
  const summaries = await toSummaries(actor, authors);
  return summaries
    .map(author => ({
      author,
      stories: stories
        .filter(s => s.authorId === author.id)
        .map(s => toStory(actor, s)),
    }))
    .filter(g => g.stories.length);
};

/** The row on Home: own first, then authors with something new, then the seen ones. */
const row = async (actor: Actor) => {
  const me = actor.profile.id;
  const running = visibleStories(actor);
  const latest = await prisma.story.groupBy({
    by: ['authorId'],
    where: {
      AND: [running, { OR: [{ authorId: me }, { author: closeAuthors(me) }] }],
    },
    _max: { createdAt: true },
    orderBy: { _max: { createdAt: 'desc' } },
    take: MAX_AUTHORS,
  });
  const authors = await prisma.profile.findMany({
    where: { id: { in: latest.map(l => l.authorId) } },
    ...withOwnerName,
  });
  const place = new Map(latest.map((l, i) => [l.authorId, i]));
  const order = (g: Awaited<ReturnType<typeof group>>[number]) =>
    (g.author.id === me ? -2 * MAX_AUTHORS : 0) +
    (g.stories.every(s => s.seen) ? MAX_AUTHORS : 0) +
    (place.get(g.author.id) ?? 0);
  return (await group(actor, authors)).sort((a, b) => order(a) - order(b));
};

const ofProfile = async (actor: Actor, authorId: string) => {
  const author = await prisma.profile.findUnique({
    where: { id: authorId },
    ...withOwnerName,
  });
  return author ? ((await group(actor, [author]))[0]?.stories ?? []) : [];
};

/** The own view is not counted. */
const view = async (actor: Actor, id: string) => {
  const story = await visible(actor, id);
  if (story.authorId === actor.profile.id) return;
  await prisma.storyView.createMany({
    data: { storyId: id, viewerId: actor.profile.id },
    skipDuplicates: true,
  });
};

const setPaw = async (actor: Actor, id: string, reacted: boolean) => {
  const story = await visible(actor, id);
  const viewerId = actor.profile.id;
  if (story.authorId === viewerId)
    throw new AppError(400, 'This is your own story', 'OWN_STORY');
  await prisma.storyView.upsert({
    where: { storyId_viewerId: { storyId: id, viewerId } },
    create: { storyId: id, viewerId, reacted },
    update: { reacted },
  });
  return toStory(actor, await visible(actor, id));
};

const listViewers = async (
  actor: Actor,
  id: string,
  { cursor, limit }: CursorQuery,
) => {
  await own(actor, id);
  const after = cursor ? decodeCursor(cursor, timeCursor) : null;
  const rows = await prisma.storyView.findMany({
    where: {
      storyId: id,
      viewer: visibilityFilter(actor.userId),
      ...(after && {
        OR: [
          { viewedAt: { lt: after[0] } },
          { viewedAt: after[0], viewerId: { lt: after[1] } },
        ],
      }),
    },
    include: { viewer: withOwnerName },
    orderBy: [{ viewedAt: 'desc' }, { viewerId: 'desc' }],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, v =>
    encodeCursor([v.viewedAt.toISOString(), v.viewerId]),
  );
  const summaries = await toSummaries(
    actor,
    page.map(v => v.viewer),
  );
  return {
    items: summaries.map((s, i) => ({ ...s, pawed: page[i]!.reacted })),
    meta,
  };
};

const remove = async (actor: Actor, id: string) => {
  await own(actor, id);
  await prisma.story.update({
    where: { id },
    // The nightly job removes expired stories with their files.
    data: { status: 'DELETED', expiresAt: new Date() },
  });
};

export const StoriesService = {
  create,
  listViewers,
  ofProfile,
  remove,
  row,
  setPaw,
  view,
  visible,
};
