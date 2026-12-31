import type { RequestHandler, Response } from 'express';
import { z } from 'zod';
import { prisma, type Profile } from '@/util/db';
import AppError from '../errors/AppError';
import { currentAuth } from './auth';

export type Actor = { userId: string; profile: Profile };

/** Reads `X-Profile-Id` and checks, on every request, that this user owns it. */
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
  const profile = await prisma.profile.findFirst({
    where: { id: id.data, ownerId: user.id, deletedAt: null },
  });
  if (!profile)
    throw new AppError(403, 'This is not your profile', 'PROFILE_NOT_OWNED');
  if (user.status === 'PENDING_DELETION') {
    throw new AppError(
      403,
      'This account is being deleted',
      'ACCOUNT_PENDING_DELETION',
    );
  }
  if (profile.hiddenAt && req.method !== 'GET') {
    throw new AppError(
      403,
      'A moderator has hidden this profile',
      'PROFILE_HIDDEN',
    );
  }
  res.locals.actor = { userId: user.id, profile } satisfies Actor;
  next();
};

export const currentActor = (res: Response) => res.locals.actor as Actor;
export default actAs;
