import type { Prisma } from '@/util/db';
import type { Actor } from '../../middlewares/actAs';
import { visibilityFilter } from '../profiles/visibility';

/** The acting profile is an approved follower of the author. */
const followedBy = (me: string): Prisma.ProfileWhereInput => ({
  followers: { some: { followerId: me, approvedAt: { not: null } } },
});
const friendOf = (me: string): Prisma.ProfileWhereInput => ({
  OR: [
    { friendshipsA: { some: { profileBId: me } } },
    { friendshipsB: { some: { profileAId: me } } },
  ],
});

/** Which posts this profile may see. Every list, count of a list and direct link uses it. */
export const visiblePosts = ({
  userId,
  profile,
}: Actor): Prisma.PostWhereInput => ({
  status: 'ACTIVE',
  OR: [
    { author: { ownerId: userId, deletedAt: null } },
    {
      author: visibilityFilter(userId),
      OR: [
        { visibility: 'PUBLIC', author: { isPrivate: false } },
        {
          visibility: { in: ['PUBLIC', 'FOLLOWERS'] },
          author: followedBy(profile.id),
        },
        // Friends stay friends when one of them stops following.
        { author: friendOf(profile.id) },
      ],
    },
  ],
});

/** Stories go to everyone who may see the profile's content. */
export const visibleStories = (
  { userId, profile }: Actor,
  now = new Date(),
): Prisma.StoryWhereInput => ({
  status: 'ACTIVE',
  expiresAt: { gt: now },
  OR: [
    { author: { ownerId: userId, deletedAt: null } },
    {
      author: {
        AND: [
          visibilityFilter(userId),
          {
            OR: [
              { isPrivate: false },
              followedBy(profile.id),
              friendOf(profile.id),
            ],
          },
        ],
      },
    },
  ],
});

/** Authors whose posts and stories the acting profile asked for: follows and friends. */
export const closeAuthors = (me: string): Prisma.ProfileWhereInput => ({
  mutesReceived: { none: { muterId: me } },
  OR: [followedBy(me), friendOf(me)],
});
