import type { Prisma } from '@/util/db';

const MAX_TAGS = 30;

/** "#DhakaPets" becomes "dhakapets". Any alphabet works, Bangla too. */
export const tagsIn = (caption: string | null | undefined) =>
  [
    ...new Set(
      [...(caption ?? '').matchAll(/#([\p{L}\p{M}\p{N}_]{1,50})/gu)].map(m =>
        m[1]!.toLowerCase(),
      ),
    ),
  ].slice(0, MAX_TAGS);

/** Makes the tag rows of a post equal to its caption and counts them. */
export const syncTags = async (
  tx: Prisma.TransactionClient,
  postId: string,
  caption: string | null | undefined,
) => {
  const tags = tagsIn(caption).sort(); // a fixed order avoids deadlocks
  const old = await tx.postHashtag.findMany({
    where: { postId },
    include: { hashtag: true },
  });
  const removed = old.filter(o => !tags.includes(o.hashtag.tag));
  if (removed.length) {
    const ids = { in: removed.map(o => o.hashtagId) };
    await tx.postHashtag.deleteMany({ where: { postId, hashtagId: ids } });
    await tx.hashtag.updateMany({
      where: { id: ids },
      data: { postCount: { decrement: 1 } },
    });
  }
  for (const tag of tags.filter(t => !old.some(o => o.hashtag.tag === t))) {
    const { id } = await tx.hashtag.upsert({
      where: { tag },
      create: { tag, postCount: 1 },
      update: { postCount: { increment: 1 } },
    });
    await tx.postHashtag.create({ data: { postId, hashtagId: id } });
  }
};
