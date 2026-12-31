import {
  type Prisma,
  prisma,
  type Profile,
  type ProfileKind,
  type Species,
} from '@/util/db';
import { likeText } from '@/util/paging';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { type AdminActor, audit } from './audit';

type ListQuery = {
  q?: string;
  kind?: ProfileKind;
  species?: Species;
  state?: 'VISIBLE' | 'HIDDEN' | 'VERIFIED' | 'PREMIUM';
  page: number;
  pageSize: number;
};
type Owned = Profile & {
  owner: { id: string; email: string; fullName: string | null };
};

const owner = { select: { id: true, email: true, fullName: true } } as const;

const toRow = (p: Owned) => ({
  id: p.id,
  kind: p.kind,
  handle: p.handle,
  name: p.name,
  avatarUrl: fileUrl(p.avatarKey),
  species: p.species,
  pageCategory: p.pageCategory,
  verified: Boolean(p.verifiedAt),
  premium: Boolean(p.premiumUntil && p.premiumUntil > new Date()),
  hidden: Boolean(p.hiddenAt),
  followerCount: p.followerCount,
  createdAt: p.createdAt.toISOString(),
  owner: p.owner,
});

const list = async ({ q, kind, species, state, page, pageSize }: ListQuery) => {
  const contains = {
    contains: q && likeText(q.replace(/^@/, '')),
    mode: 'insensitive',
  } as const;
  const where: Prisma.ProfileWhereInput = {
    deletedAt: null,
    kind,
    species,
    ...(state === 'HIDDEN' && { hiddenAt: { not: null } }),
    ...(state === 'VISIBLE' && { hiddenAt: null }),
    ...(state === 'VERIFIED' && { verifiedAt: { not: null } }),
    ...(state === 'PREMIUM' && { premiumUntil: { gt: new Date() } }),
    ...(q && {
      OR: [
        { name: contains },
        { handle: contains },
        { owner: { fullName: contains } },
      ],
    }),
  };
  const [total, rows] = await prisma.$transaction([
    prisma.profile.count({ where }),
    prisma.profile.findMany({
      where,
      include: { owner },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      skip: (page - 1) * pageSize,
      take: pageSize,
    }),
  ]);
  return { profiles: rows.map(toRow), meta: { page, pageSize, total } };
};

const get = async (id: string) => {
  const profile = await prisma.profile.findFirst({
    where: { id, deletedAt: null },
    include: { owner },
  });
  if (!profile) throw new AppError(404, 'Profile not found');
  const [reports, history] = await Promise.all([
    prisma.report.findMany({
      where: { target: 'PROFILE', targetId: id },
      orderBy: { createdAt: 'desc' },
      take: 50,
    }),
    prisma.moderationAction.findMany({
      where: { target: 'PROFILE', targetId: id },
      include: { admin: { select: { name: true } } },
      orderBy: { createdAt: 'desc' },
      take: 50,
    }),
  ]);
  return {
    ...toRow(profile),
    bio: profile.bio,
    breed: profile.breed,
    traits: profile.traits,
    isPrivate: profile.isPrivate,
    followingCount: profile.followingCount,
    friendCount: profile.friendCount,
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

/** Hidden: nobody but the owner sees it, and it cannot act. */
export const setHidden = async (
  tx: Prisma.TransactionClient,
  id: string,
  actor: AdminActor,
  hide: boolean,
  reason: string,
) => {
  const { count } = await tx.profile.updateMany({
    where: { id, deletedAt: null, hiddenAt: hide ? null : { not: null } },
    data: { hiddenAt: hide ? new Date() : null },
  });
  if (!count)
    throw new AppError(409, 'This profile has changed already', 'WRONG_STATUS');
  const { ownerId } = await tx.profile.findUniqueOrThrow({ where: { id } });
  const action = hide ? 'HIDE' : 'RESTORE';
  await tx.moderationAction.create({
    data: {
      adminId: actor.id,
      userId: ownerId,
      target: 'PROFILE',
      targetId: id,
      action,
      reason,
    },
  });
  await audit(tx, actor, {
    action: `PROFILE_${action}`,
    target: 'PROFILE',
    targetId: id,
    before: { hidden: !hide },
    after: { hidden: hide, reason },
  });
};

const changeHidden = async (
  id: string,
  actor: AdminActor,
  hide: boolean,
  reason: string,
) => {
  await prisma.$transaction(tx => setHidden(tx, id, actor, hide, reason));
  return get(id);
};

export const AdminProfilesService = { changeHidden, get, list };
