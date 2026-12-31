import type { RequestHandler, Response } from 'express';
import { z } from 'zod';
import { prisma, type Profile } from '@/util/db';
import AppError from '../errors/AppError';
import { currentAuth } from './auth';

export type Actor = { userId: string; profile: Profile };

/** Checks that this user owns the profile and may act as it. Hidden ones may only look. */
export const loadActor = async (
  userId: string,
  profileId: string,
  writes = false,
): Promise<Actor> => {
  const found = await prisma.profile.findFirst({
    where: { id: profileId, ownerId: userId, deletedAt: null },
    include: { owner: { select: { status: true } } },
  });
  if (!found) {
    throw new AppError(403, 'This is not your profile', 'PROFILE_NOT_OWNED');
  }
  const { owner, ...profile } = found;
  if (owner.status === 'PENDING_DELETION') {
    throw new AppError(
      403,
      'This account is being deleted',
      'ACCOUNT_PENDING_DELETION',
    );
  }
  if (owner.status === 'SUSPENDED' || owner.status === 'BANNED') {
    throw new AppError(403, 'This account is suspended', 'ACCOUNT_SUSPENDED');
  }
  if (profile.hiddenAt && writes) {
    throw new AppError(
      403,
      'A moderator has hidden this profile',
      'PROFILE_HIDDEN',
    );
  }
  return { userId, profile };
};

/** Reads `X-Profile-Id` and checks it on every request. */
const actAs: RequestHandler = async (req, res, next) => {
  const id = z.uuid().safeParse(req.get('x-profile-id'));
  if (!id.success) {
    throw new AppError(
      400,
      'Send the active profile in X-Profile-Id',
      'PROFILE_REQUIRED',
    );
  }
  const { user } = currentAuth(res);
  res.locals.actor = await loadActor(user.id, id.data, req.method !== 'GET');
  next();
};

export const currentActor = (res: Response) => res.locals.actor as Actor;
export default actAs;
