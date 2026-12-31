import { z } from 'zod';
import { type Prisma, prisma, type ProfileKind, type Species } from '@/util/db';
import {
  type CursorQuery,
  cutPage,
  decodeCursor,
  encodeCursor,
  likeText,
} from '@/util/paging';
import type { Actor } from '../../middlewares/actAs';
import {
  toSummaries,
  withOwnerName,
  type WithOwner,
} from '../profiles/publicProfile';
import { visibilityFilter } from '../profiles/visibility';

const popularCursor = z.tuple([z.number().int(), z.uuid()]);
const popularFirst = [{ followerCount: 'desc' }, { id: 'desc' }] as const;

type Query = CursorQuery & { q: string; kind?: ProfileKind; species?: Species };

/** Finds text anywhere in the name, the handle or the owner's name; popular ones first. */
const profiles = async (
  actor: Actor,
  { q, kind, species, cursor, limit }: Query,
) => {
  const text = q.replace(/^@/, '');
  const contains = { contains: likeText(text), mode: 'insensitive' } as const;
  const after = cursor ? decodeCursor(cursor, popularCursor) : null;
  const base = {
    AND: [visibilityFilter(actor.userId), { kind, species }],
  } satisfies Prisma.ProfileWhereInput;

  // An exact handle always comes first, however few followers it has.
  const exact = await prisma.profile.findFirst({
    where: { ...base, handle: text.toLowerCase() },
    ...withOwnerName,
  });
  const rows = await prisma.profile.findMany({
    where: {
      AND: [
        base,
        {
          OR: [
            { name: contains },
            { handle: contains },
            { owner: { fullName: contains } },
          ],
        },
        ...(exact ? [{ id: { not: exact.id } }] : []),
        ...(after
          ? [
              {
                OR: [
                  { followerCount: { lt: after[0] } },
                  { followerCount: after[0], id: { lt: after[1] } },
                ],
              },
            ]
          : []),
      ],
    },
    ...withOwnerName,
    orderBy: [...popularFirst],
    take: limit + 1,
  });
  const { page, meta } = cutPage(rows, limit, p =>
    encodeCursor([p.followerCount, p.id]),
  );
  const found = exact && !after ? [exact, ...page] : page;
  return { items: await toSummaries(actor, found), meta };
};

/** Popular profiles from the same city, then the same species, then anywhere. */
const suggested = async (actor: Actor, limit: number) => {
  const { cityId } = await prisma.user.findUniqueOrThrow({
    where: { id: actor.userId },
  });
  const me = actor.profile.id;
  const base: Prisma.ProfileWhereInput = {
    ...visibilityFilter(actor.userId),
    ownerId: { not: actor.userId },
    followers: { none: { followerId: me } },
    requestsReceived: { none: { requesterId: me, status: 'PENDING' } },
    mutesReceived: { none: { muterId: me } },
  };
  const { species } = actor.profile;
  const steps: Prisma.ProfileWhereInput[] = [
    ...(cityId && species ? [{ owner: { cityId }, species }] : []),
    ...(cityId ? [{ owner: { cityId } }] : []),
    ...(species ? [{ species }] : []),
    {},
  ];
  const found: WithOwner[] = [];
  const pick = (step: Prisma.ProfileWhereInput) =>
    prisma.profile.findMany({
      where: { AND: [base, step, { id: { notIn: found.map(p => p.id) } }] },
      ...withOwnerName,
      orderBy: [...popularFirst],
      take: limit - found.length,
    });
  for (const step of steps) {
    if (found.length < limit) found.push(...(await pick(step)));
  }
  return toSummaries(actor, found);
};

export const SearchService = { profiles, suggested };
