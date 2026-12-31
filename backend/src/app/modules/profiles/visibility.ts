import type { Prisma } from '@/util/db';

/**
 * Which profiles this user may see at all. Every list, search and direct link uses it.
 * A block is between owners, so it hides all pets and pages of both sides.
 */
export const visibilityFilter = (
  viewerUserId: string,
): Prisma.ProfileWhereInput => ({
  deletedAt: null,
  hiddenAt: null,
  owner: {
    // A suspension that ran out counts as active; the next login clears it.
    OR: [
      { status: 'ACTIVE' },
      { status: 'SUSPENDED', suspendedUntil: { lte: new Date() } },
    ],
    blocksMade: { none: { blockedId: viewerUserId } },
    blocksReceived: { none: { blockerId: viewerUserId } },
  },
});
