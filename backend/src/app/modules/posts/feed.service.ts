import { randomUUID } from 'node:crypto';
import { z } from 'zod';
import { type PostKind, prisma } from '@/util/db';
import { type CursorQuery, decodeCursor, encodeCursor } from '@/util/paging';
import { redis } from '@/util/redis';
import { getSetting } from '@/util/settings';
import type { Actor } from '../../middlewares/actAs';
import { toPosts, withPost } from './postShape';
import { closeAuthors, visiblePosts } from './visiblePosts';

const CANDIDATES = 300;
const SNAPSHOT_SECONDS = 30 * 60;

export type Weights = {
  friend: number;
  following: number;
  city: number;
  other: number;
  premium: number;
};
export type Candidate = {
  id: string;
  authorId: string;
  paws: number;
  comments: number;
  publishedAt: Date;
  affinity: keyof Omit<Weights, 'premium'>;
  premium: boolean;
};

/** The formula of 01-PRODUCT, section 4. */
export const scoreOf = (c: Candidate, w: Weights, now: number) => {
  const ageHours = Math.max(0, now - c.publishedAt.getTime()) / 3_600_000;
  const interest = 1 + Math.log(1 + c.paws + 2 * c.comments);
  return (
    (interest * w[c.affinity] * (c.premium ? w.premium : 1)) /
    (ageHours + 2) ** 1.3
  );
};

/** Never more than two posts in a row by one author, while another author is left. */
export const mixAuthors = <T extends { authorId: string }>(sorted: T[]) => {
  const rest = [...sorted];
  const mixed: T[] = [];
  while (rest.length) {
    const [a, b] = mixed.slice(-2);
    const tired = a && b && a.authorId === b.authorId ? a.authorId : null;
    const next = Math.max(
      0,
      rest.findIndex(p => p.authorId !== tired),
    );
    mixed.push(...rest.splice(next, 1));
  }
  return mixed;
};

const rank = async (actor: Actor, kind: PostKind) => {
  const me = actor.profile.id;
  const { cityId } = await prisma.user.findUniqueOrThrow({
    where: { id: actor.userId },
  });
  const close = {
    OR: [{ authorId: me }, { author: closeAuthors(me) }],
  };
  const pick = (part: object) =>
    prisma.post.findMany({
      where: {
        AND: [
          visiblePosts(actor),
          {
            kind,
            author: { mutesReceived: { none: { muterId: me } } },
          },
          part,
        ],
      },
      select: {
        id: true,
        authorId: true,
        reactionCount: true,
        commentCount: true,
        publishedAt: true,
        createdAt: true,
        author: {
          select: { premiumUntil: true, owner: { select: { cityId: true } } },
        },
      },
      orderBy: { publishedAt: 'desc' },
      take: CANDIDATES,
    });
  // Two lists, so many strangers cannot push friends out.
  const [near, far, friendships, friend, following, city, other, premium] =
    await Promise.all([
      pick(close),
      pick({ NOT: close }),
      prisma.friendship.findMany({
        where: { OR: [{ profileAId: me }, { profileBId: me }] },
      }),
      getSetting('feed.friend'),
      getSetting('feed.following'),
      getSetting('feed.city'),
      getSetting('feed.other'),
      getSetting('feed.premium'),
    ]);
  const friends = new Set(
    friendships.map(f => (f.profileAId === me ? f.profileBId : f.profileAId)),
  );
  const weights = { friend, following, city, other, premium };
  const now = Date.now();

  const scored = [
    ...near.map(p => ({ p, isNear: true })),
    ...far.map(p => ({ p, isNear: false })),
  ].map(({ p, isNear }) => {
    const candidate: Candidate = {
      id: p.id,
      authorId: p.authorId,
      paws: p.reactionCount,
      comments: p.commentCount,
      publishedAt: p.publishedAt ?? p.createdAt,
      affinity: friends.has(p.authorId)
        ? 'friend'
        : isNear
          ? 'following'
          : cityId && p.author.owner.cityId === cityId
            ? 'city'
            : 'other',
      premium: Boolean(
        p.author.premiumUntil && p.author.premiumUntil.getTime() > now,
      ),
    };
    return {
      id: p.id,
      authorId: p.authorId,
      score: scoreOf(candidate, weights, now),
    };
  });
  return mixAuthors(scored.sort((x, y) => y.score - x.score)).map(p => p.id);
};

const feedCursor = z.tuple([z.uuid(), z.number().int().min(0)]);

/**
 * The first page ranks everything and keeps the order for half an hour, so the next pages
 * have no gaps or repeats. Each page checks again what may be seen.
 */
const listKind = async (
  actor: Actor,
  kind: PostKind,
  { cursor, limit }: CursorQuery,
) => {
  const prefix = kind === 'REEL' ? 'reels' : 'feed';
  const key = (snapshot: string) => `${prefix}:${actor.profile.id}:${snapshot}`;
  let [snapshot, offset] = cursor
    ? decodeCursor(cursor, feedCursor)
    : [randomUUID(), 0];
  const saved = cursor ? await redis.get(key(snapshot)) : null;
  let ids: string[];
  if (saved) ids = JSON.parse(saved) as string[];
  else {
    ids = await rank(actor, kind);
    snapshot = randomUUID();
    await redis.set(key(snapshot), JSON.stringify(ids), 'EX', SNAPSHOT_SECONDS);
  }

  const wanted = ids.slice(offset, offset + limit);
  const found = await prisma.post.findMany({
    where: { AND: [{ id: { in: wanted } }, visiblePosts(actor)] },
    ...withPost,
  });
  const posts = wanted.flatMap(id => found.find(p => p.id === id) ?? []);
  offset += limit;
  return {
    items: await toPosts(actor, posts),
    meta: {
      nextCursor: offset < ids.length ? encodeCursor([snapshot, offset]) : null,
    },
  };
};

const list = (actor: Actor, query: CursorQuery) =>
  listKind(actor, 'POST', query);
const reels = (actor: Actor, query: CursorQuery) =>
  listKind(actor, 'REEL', query);

export const FeedService = { list, reels };
