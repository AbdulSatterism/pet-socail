import { prisma } from '@/util/db';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { MediaService } from '../media/media.service';
import { toOwnProfile } from '../profiles/profiles.service';

export type OwnerInput = {
  fullName: string;
  cityId: number;
  areaId?: number;
  bio?: string;
  avatarMediaId?: string;
};

const get = async (userId: string) => {
  const user = await prisma.user.findUniqueOrThrow({
    where: { id: userId },
    include: {
      city: true,
      area: true,
      profiles: {
        where: { deletedAt: null },
        orderBy: [{ isPrimary: 'desc' }, { createdAt: 'asc' }],
      },
    },
  });
  // The app opens the first unfinished setup page, also after a restart.
  const nextStep =
    !user.fullName || !user.cityId
      ? 'OWNER_PROFILE'
      : !user.profiles.some(p => p.kind === 'PET')
        ? 'PET_PROFILE'
        : 'DONE';
  return {
    id: user.id,
    email: user.email,
    fullName: user.fullName,
    avatarUrl: fileUrl(user.avatarKey),
    bio: user.bio,
    city: user.city && { id: user.city.id, name: user.city.name },
    area: user.area && { id: user.area.id, name: user.area.name },
    activeProfileId: user.activeProfileId,
    profiles: user.profiles.map(toOwnProfile),
    hasPassword: Boolean(user.passwordHash),
    deleteAfter: user.deleteAfter?.toISOString() ?? null,
    nextStep,
  };
};

const updateOwner = async (userId: string, input: OwnerInput) => {
  const city = await prisma.city.findUnique({
    where: { id: input.cityId },
    include: { areas: { select: { id: true } } },
  });
  const areaFits = input.areaId
    ? city?.areas.some(a => a.id === input.areaId)
    : city?.areas.length === 0;
  if (!areaFits) {
    throw new AppError(400, 'Choose an area of this city', 'VALIDATION_ERROR', [
      { path: city ? 'areaId' : 'cityId', message: 'is not valid' },
    ]);
  }
  await prisma.user.update({
    where: { id: userId },
    data: {
      fullName: input.fullName,
      cityId: input.cityId,
      areaId: input.areaId ?? null,
      bio: input.bio ?? null,
      ...(input.avatarMediaId && {
        avatarKey: await MediaService.avatarKey(userId, input.avatarMediaId),
      }),
    },
  });
  return get(userId);
};

export const MeService = { get, updateOwner };
