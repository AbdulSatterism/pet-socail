import {
  Prisma,
  prisma,
  type Profile,
  type Species,
  type PetGender,
} from '@/util/db';
import { getSetting } from '@/util/settings';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { MediaService } from '../media/media.service';
import { handleBase, handleCandidates } from './handle';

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
  isPrimary: p.isPrimary,
});

const isTakenHandle = (err: unknown) =>
  err instanceof Prisma.PrismaClientKnownRequestError &&
  err.code === 'P2002' &&
  JSON.stringify(err.meta).includes('handle');

const createPet = async (
  userId: string,
  { avatarMediaId, birthDate, ...pet }: PetInput,
) => {
  const avatarKey =
    avatarMediaId && (await MediaService.avatarKey(userId, avatarMediaId));
  const maxPets = await getSetting('profile.maxPets');

  for (const handle of handleCandidates(handleBase(pet.name, pet.species))) {
    try {
      return await prisma.$transaction(async tx => {
        // Locks the owner, so two quick taps cannot make two primary pets.
        await tx.$queryRaw`SELECT id FROM "User" WHERE id = ${userId}::uuid FOR UPDATE`;
        const count = await tx.profile.count({
          where: { ownerId: userId, kind: 'PET', deletedAt: null },
        });
        if (count >= maxPets) {
          throw new AppError(
            409,
            'You have the most pets one account can have',
            'PET_LIMIT',
          );
        }
        const profile = await tx.profile.create({
          data: {
            ...pet,
            handle,
            ownerId: userId,
            kind: 'PET',
            isPrimary: count === 0,
            avatarKey,
            birthDate: birthDate && new Date(birthDate),
          },
        });
        if (count === 0) {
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

export const ProfilesService = { createPet };
