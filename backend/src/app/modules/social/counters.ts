import { Prisma, prisma } from '@/util/db';

type Db = Prisma.TransactionClient;

const follows = (column: 'followerId' | 'followingId') => Prisma.sql`
  (SELECT count(*)::int FROM "Follow" f
    WHERE f.${Prisma.raw(`"${column}"`)} = p.id AND f."approvedAt" IS NOT NULL)`;
const friends = Prisma.sql`
  (SELECT count(*)::int FROM "Friendship" f WHERE p.id IN (f."profileAId", f."profileBId"))`;

/** Counts again from the rows. For changes that touch many rows at once. */
export const recount = async (db: Db, ids: string[]) => {
  if (!ids.length) return;
  await db.$executeRaw`
    UPDATE "Profile" p SET
      "followerCount" = ${follows('followingId')},
      "followingCount" = ${follows('followerId')},
      "friendCount" = ${friends}
    WHERE p.id = ANY(${ids}::uuid[])`;
};

/** Nightly: corrects only the profiles whose numbers have drifted. */
export const repairCounters = () => prisma.$executeRaw`
  UPDATE "Profile" SET
    "followerCount" = c.followers, "followingCount" = c.following, "friendCount" = c.friends
  FROM (
    SELECT p.id, ${follows('followingId')} AS followers,
      ${follows('followerId')} AS following, ${friends} AS friends
    FROM "Profile" p
  ) c
  WHERE "Profile".id = c.id AND
    ("Profile"."followerCount", "Profile"."followingCount", "Profile"."friendCount")
      IS DISTINCT FROM (c.followers, c.following, c.friends)`;
