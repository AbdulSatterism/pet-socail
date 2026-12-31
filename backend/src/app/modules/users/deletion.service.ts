import argon2 from 'argon2';
import { emailQueue } from '@/queues';
import { prisma, type User } from '@/util/db';
import { getSetting } from '@/util/settings';
import AppError from '../../errors/AppError';
import { SessionService } from '../auth/session.service';
import { MediaService } from '../media/media.service';
import { recount } from '../social/counters';

/** Hides the account at once, logs out everywhere and starts the wait. */
const request = async (user: User, password?: string) => {
  // Someone who logs in with Google only has no password to ask for.
  if (
    user.passwordHash &&
    !(await argon2.verify(user.passwordHash, password ?? ''))
  ) {
    throw new AppError(400, 'The password is wrong', 'PASSWORD_WRONG');
  }
  const days = await getSetting('account.deletionDays');
  const deleteAfter = new Date(Date.now() + days * 86_400_000);
  const { count } = await prisma.user.updateMany({
    where: { id: user.id, status: 'ACTIVE' },
    data: { status: 'PENDING_DELETION', deleteAfter },
  });
  if (!count) throw new AppError(409, 'This account is already being deleted');
  await SessionService.revokeAll(user.id);
  await emailQueue.add('deletion-requested', {
    template: 'deletion-requested',
    to: user.email,
    date: deleteAfter.toISOString().slice(0, 10),
  });
};

const cancel = async (userId: string) => {
  const { count } = await prisma.user.updateMany({
    where: { id: userId, status: 'PENDING_DELETION' },
    data: { status: 'ACTIVE', deleteAfter: null },
  });
  if (!count) throw new AppError(409, 'This account is not being deleted');
};

/**
 * Removes personal data after the wait. The empty user row stays, because payments and
 * moderation records point to it. Deleting the profiles removes everything they made.
 */
const purge = async (now = new Date()) => {
  const due = await prisma.user.findMany({
    where: { status: 'PENDING_DELETION', deleteAfter: { lte: now } },
    select: { id: true, email: true },
  });
  for (const { id, email } of due) {
    await prisma.$transaction(async tx => {
      const { count } = await tx.user.updateMany({
        // Checked again: the user may have come back a moment ago.
        where: { id, status: 'PENDING_DELETION', deleteAfter: { lte: now } },
        data: {
          status: 'DELETED',
          email: `deleted-${id}@deleted.invalid`,
          phone: null,
          passwordHash: null,
          googleId: null,
          appleId: null,
          fullName: null,
          avatarKey: null,
          bio: null,
          cityId: null,
          areaId: null,
          activeProfileId: null,
          deleteAfter: null,
        },
      });
      if (!count) return;
      const profiles = await tx.profile.findMany({
        where: { ownerId: id },
        select: { id: true },
      });
      const ids = { in: profiles.map(p => p.id) };
      const ties = await tx.follow.findMany({
        where: { OR: [{ followerId: ids }, { followingId: ids }] },
      });
      const friends = await tx.friendship.findMany({
        where: { OR: [{ profileAId: ids }, { profileBId: ids }] },
      });
      // Keeps the rows of the files, which would go with the posts and stories.
      await tx.media.updateMany({
        where: { uploaderId: id },
        data: {
          postId: null,
          storyId: null,
          listingId: null,
          eventId: null,
          messageId: null,
        },
      });
      await tx.profile.deleteMany({ where: { ownerId: id } });
      await tx.session.deleteMany({ where: { userId: id } });
      await tx.deviceToken.deleteMany({ where: { userId: id } });
      await tx.block.deleteMany({
        where: { OR: [{ blockerId: id }, { blockedId: id }] },
      });
      await tx.otpCode.deleteMany({ where: { email } });
      await recount(tx, [
        ...ties.flatMap(t => [t.followerId, t.followingId]),
        ...friends.flatMap(f => [f.profileAId, f.profileBId]),
      ]);
    });
  }

  // Files last. If this stops halfway, the next night finishes it.
  const deleted = await prisma.user.findMany({
    where: { status: 'DELETED' },
    select: { id: true },
  });
  await MediaService.destroy(
    await prisma.media.findMany({
      where: { uploaderId: { in: deleted.map(u => u.id) } },
    }),
  );
};

export const DeletionService = { cancel, purge, request };
