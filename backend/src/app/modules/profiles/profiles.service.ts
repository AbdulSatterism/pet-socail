import { z } from 'zod';
import {
  type MessagePolicy,
  type PageCategory,
  type PetGender,
  Prisma,
  prisma,
  type Profile,
  type Species,
} from '@/util/db';
import { getSetting } from '@/util/settings';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import type { Actor } from '../../middlewares/actAs';
import { MediaService } from '../media/media.service';
import { recount } from '../social/counters';
import { handleBase, handleCandidates } from './handle';
import { toPublicProfile, toSummaries, withOwnerName } from './publicProfile';
import { visibilityFilter } from './visibility';

export type PetInput = {
  name: string;
  species: Species;
  breed?: string;
  bio?: string;
  gender?: PetGender;
  birthDate?: string;
  traits?: string[];
  avatarMediaId?: string;
};
export type PageInput = {
  name: string;
  pageCategory: PageCategory;
  bio?: string;
  avatarMediaId?: string;
};
/** Missing fields stay as they are; null empties one. */
export type ProfileChanges = {
  name?: string;
  species?: Species;
  breed?: string | null;
  bio?: string | null;
  gender?: PetGender | null;
  birthDate?: string | null;
  traits?: string[];
  pageCategory?: PageCategory;
  isPrivate?: boolean;
  messagePolicy?: MessagePolicy;
  avatarMediaId?: string;
};

export const toOwnProfile = (p: Profile) => ({
  id: p.id,
  kind: p.kind,
  handle: p.handle,
  name: p.name,
  avatarUrl: fileUrl(p.avatarKey),
  bio: p.bio,
  species: p.species,
  breed: p.breed,
  gender: p.gender,
  birthDate: p.birthDate?.toISOString().slice(0, 10) ?? null,
  traits: p.traits,
  pageCategory: p.pageCategory,
  isPrimary: p.isPrimary,
  isPrivate: p.isPrivate,
  messagePolicy: p.messagePolicy,
  hidden: Boolean(p.hiddenAt),
});

const isTakenHandle = (err: unknown) =>
  err instanceof Prisma.PrismaClientKnownRequestError &&
  err.code === 'P2002' &&
  JSON.stringify(err.meta).includes('handle');

type NewProfile = Omit<
  Prisma.ProfileUncheckedCreateInput,
  'handle' | 'ownerId' | 'isPrimary'
> & {
  kind: 'PET' | 'PAGE';
};

const create = async (
  userId: string,
  data: NewProfile,
  handleFallback: string,
) => {
  const isPet = data.kind === 'PET';
  const max = await getSetting(isPet ? 'profile.maxPets' : 'profile.maxPages');

  for (const handle of handleCandidates(
    handleBase(data.name, handleFallback),
  )) {
    try {
      return await prisma.$transaction(async tx => {
        // Locks the owner, so two quick taps cannot make two primary pets.
        await tx.$queryRaw`SELECT id FROM "User" WHERE id = ${userId}::uuid FOR UPDATE`;
        const count = await tx.profile.count({
          where: { ownerId: userId, kind: data.kind, deletedAt: null },
        });
        if (count >= max) {
          throw new AppError(
            409,
            'You have the most profiles of this kind one account can have',
            isPet ? 'PET_LIMIT' : 'PAGE_LIMIT',
          );
        }
        const isPrimary = isPet && count === 0;
        const profile = await tx.profile.create({
          data: { ...data, handle, ownerId: userId, isPrimary },
        });
        if (isPrimary) {
          await tx.user.update({
            where: { id: userId },
            data: { activeProfileId: profile.id },
          });
        }
        return toOwnProfile(profile);
      });
    } catch (err) {
      if (!isTakenHandle(err)) throw err;
    }
  }
  throw new AppError(
    409,
    'Could not find a free name. Please try again.',
    'HANDLE_TAKEN',
  );
};

const createPet = async (
  userId: string,
  { avatarMediaId, birthDate, ...pet }: PetInput,
) =>
  create(
    userId,
    {
      ...pet,
      kind: 'PET',
      avatarKey:
        avatarMediaId && (await MediaService.avatarKey(userId, avatarMediaId)),
      birthDate: birthDate && new Date(birthDate),
    },
    pet.species,
  );

const createPage = async (
  userId: string,
  { avatarMediaId, ...page }: PageInput,
) =>
  create(
    userId,
    {
      ...page,
      kind: 'PAGE',
      avatarKey:
        avatarMediaId && (await MediaService.avatarKey(userId, avatarMediaId)),
    },
    'page',
  );

const own = async (userId: string, id: string) => {
  const profile = await prisma.profile.findFirst({
    where: { id, ownerId: userId, deletedAt: null },
  });
  if (!profile)
    throw new AppError(403, 'This is not your profile', 'PROFILE_NOT_OWNED');
  return profile;
};

const update = async (
  userId: string,
  id: string,
  {
    avatarMediaId,
    birthDate,
    species,
    breed,
    gender,
    traits,
    pageCategory,
    ...rest
  }: ProfileChanges,
) => {
  const profile = await own(userId, id);
  const kindFields =
    profile.kind === 'PET'
      ? {
          species,
          breed,
          gender,
          traits,
          birthDate: birthDate ? new Date(birthDate) : birthDate,
        }
      : { pageCategory };
  const avatarKey =
    avatarMediaId && (await MediaService.avatarKey(userId, avatarMediaId));

  return prisma.$transaction(async tx => {
    const saved = await tx.profile.update({
      where: { id },
      data: { ...rest, ...kindFields, avatarKey },
    });
    if (profile.isPrivate && !saved.isPrivate) {
      // Nobody has to wait for a public profile.
      const waiting = await tx.follow.findMany({
        where: { followingId: id, approvedAt: null },
      });
      await tx.follow.updateMany({
        where: { followingId: id, approvedAt: null },
        data: { approvedAt: new Date() },
      });
      if (waiting.length)
        await recount(tx, [id, ...waiting.map(f => f.followerId)]);
    }
    return toOwnProfile(saved);
  });
};

const activate = async (userId: string, id: string) => {
  await own(userId, id);
  await prisma.user.update({
    where: { id: userId },
    data: { activeProfileId: id },
  });
};

/** By id or handle. A blocked, hidden or unknown profile gives the same answer. */
const get = async (actor: Actor, ref: string) => {
  const where = z.uuid().safeParse(ref).success
    ? { id: ref }
    : { handle: ref.replace(/^@/, '').toLowerCase() };
  const profile = await prisma.profile.findFirst({
    where: {
      AND: [
        where,
        {
          OR: [
            visibilityFilter(actor.userId),
            { ownerId: actor.userId, deletedAt: null },
          ],
        },
      ],
    },
    include: {
      owner: {
        select: {
          fullName: true,
          city: { select: { name: true } },
          area: { select: { name: true } },
        },
      },
    },
  });
  if (!profile) throw new AppError(404, 'Profile not found');
  return toPublicProfile(actor, profile);
};

/** In the order asked for. Used for recent searches, so blocks apply there too. */
const getMany = async (actor: Actor, ids: string[]) => {
  const found = await prisma.profile.findMany({
    where: { AND: [{ id: { in: ids } }, visibilityFilter(actor.userId)] },
    ...withOwnerName,
  });
  const items = await toSummaries(actor, found);
  return ids.flatMap(id => items.find(item => item.id === id) ?? []);
};

export const ProfilesService = {
  activate,
  createPage,
  createPet,
  get,
  getMany,
  update,
};
