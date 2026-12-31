import { Prisma, prisma } from '@/util/db';

type Db = Prisma.TransactionClient;

const follows = (column: 'followerId' | 'followingId') => Prisma.sql`
  (SELECT count(*)::int FROM "Follow" f
    WHERE f.${Prisma.raw(`"${column}"`)} = p.id AND f."approvedAt" IS NOT NULL)`;
const friends = Prisma.sql`
  (SELECT count(*)::int FROM "Friendship" f WHERE p.id IN (f."profileAId", f."profileBId"))`;

const postsOfProfile = Prisma.sql`
  (SELECT count(*)::int FROM "Post" x WHERE x."authorId" = p.id AND x.status = 'ACTIVE')`;
/** A hidden comment takes its replies out of the number too. */
const commentsOfPost = Prisma.sql`
  (SELECT count(*)::int FROM "Comment" x LEFT JOIN "Comment" up ON up.id = x."parentId"
    WHERE x."postId" = p.id AND x.status = 'ACTIVE' AND (up.id IS NULL OR up.status = 'ACTIVE'))`;
const repliesOfComment = Prisma.sql`
  (SELECT count(*)::int FROM "Comment" x WHERE x."parentId" = c.id AND x.status = 'ACTIVE')`;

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

const repairTies = () => prisma.$executeRaw`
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

/** After a comment or a whole thread went away or came back. */
export const recountComments = async (
  db: Db,
  postId: string,
  parentId: string | null,
) => {
  await db.$executeRaw`
    UPDATE "Post" p SET "commentCount" = ${commentsOfPost} WHERE p.id = ${postId}::uuid`;
  if (parentId) {
    await db.$executeRaw`
      UPDATE "Comment" c SET "replyCount" = ${repliesOfComment} WHERE c.id = ${parentId}::uuid`;
  }
};

const repairContent = [
  Prisma.sql`UPDATE "Profile" p SET "postCount" = n.posts
    FROM (SELECT p.id, ${postsOfProfile} AS posts FROM "Profile" p) n
    WHERE p.id = n.id AND p."postCount" <> n.posts`,
  Prisma.sql`UPDATE "Post" SET
      "reactionCount" = n.paws, "commentCount" = n.comments, "saveCount" = n.saves
    FROM (SELECT p.id, ${commentsOfPost} AS comments,
        (SELECT count(*)::int FROM "PostReaction" r WHERE r."postId" = p.id) AS paws,
        (SELECT count(*)::int FROM "SavedPost" s WHERE s."postId" = p.id) AS saves
      FROM "Post" p) n
    WHERE "Post".id = n.id AND
      ("Post"."reactionCount", "Post"."commentCount", "Post"."saveCount")
        IS DISTINCT FROM (n.paws, n.comments, n.saves)`,
  Prisma.sql`UPDATE "Comment" SET "reactionCount" = n.paws, "replyCount" = n.replies
    FROM (SELECT c.id, ${repliesOfComment} AS replies,
        (SELECT count(*)::int FROM "CommentReaction" r WHERE r."commentId" = c.id) AS paws
      FROM "Comment" c) n
    WHERE "Comment".id = n.id AND
      ("Comment"."reactionCount", "Comment"."replyCount") IS DISTINCT FROM (n.paws, n.replies)`,
  Prisma.sql`UPDATE "Hashtag" SET "postCount" = n.posts
    FROM (SELECT h.id, (SELECT count(*)::int FROM "PostHashtag" t
        WHERE t."hashtagId" = h.id) AS posts FROM "Hashtag" h) n
    WHERE "Hashtag".id = n.id AND "Hashtag"."postCount" <> n.posts`,
];

/** Nightly: corrects only rows whose numbers have drifted. Returns how many. */
export const repairCounters = async () => {
  let repaired = await repairTies();
  for (const statement of repairContent)
    repaired += await prisma.$executeRaw(statement);
  return repaired;
};
