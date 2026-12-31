import { z } from 'zod';
import config from '@/config';
import { type Media, type Post, prisma, Visibility } from '@/util/db';
import { fileUrl } from '@/util/storage';
import type { Actor } from '../../middlewares/actAs';
import {
  summarySchema,
  toSummaries,
  withOwnerName,
  type WithOwner,
} from '../profiles/publicProfile';

export const pictureSchema = z.object({
  id: z.uuid(),
  url: z.string(),
  thumbUrl: z.string(),
  width: z.number().int(),
  height: z.number().int(),
});
export const postSchema = z.object({
  id: z.uuid(),
  author: summarySchema,
  caption: z.string().nullable(),
  visibility: z.enum(Visibility),
  commentsLocked: z.boolean(),
  pictures: z.array(pictureSchema),
  reactionCount: z.number().int(),
  commentCount: z.number().int(),
  pawed: z.boolean(),
  saved: z.boolean(),
  publishedAt: z.iso.datetime(),
  edited: z.boolean(),
  /** Null when people outside the app may not see it. */
  shareUrl: z.string().nullable(),
});

export const withPost = {
  include: { author: withOwnerName, media: { orderBy: { position: 'asc' } } },
} as const;
export type FullPost = Post & { author: WithOwner; media: Media[] };

export const toPicture = (m: Media) => ({
  id: m.id,
  url: fileUrl(m.key)!,
  thumbUrl: fileUrl(m.thumbKey ?? m.key)!,
  width: m.width ?? 1,
  height: m.height ?? 1,
});

export const toPosts = async (actor: Actor, posts: FullPost[]) => {
  if (!posts.length) return [];
  const me = actor.profile.id;
  const ids = { in: posts.map(p => p.id) };
  const authors = [...new Map(posts.map(p => [p.authorId, p.author])).values()];
  const [paws, saves, summaries] = await Promise.all([
    prisma.postReaction.findMany({ where: { profileId: me, postId: ids } }),
    prisma.savedPost.findMany({ where: { profileId: me, postId: ids } }),
    toSummaries(actor, authors),
  ]);
  return posts.map(p => ({
    id: p.id,
    author: summaries.find(s => s.id === p.authorId)!,
    caption: p.caption,
    visibility: p.visibility,
    commentsLocked: p.commentsLocked,
    pictures: p.media.map(toPicture),
    reactionCount: p.reactionCount,
    commentCount: p.commentCount,
    pawed: paws.some(r => r.postId === p.id),
    saved: saves.some(s => s.postId === p.id),
    publishedAt: (p.publishedAt ?? p.createdAt).toISOString(),
    edited: Boolean(p.editedAt),
    shareUrl:
      p.visibility === 'PUBLIC' && !p.author.isPrivate
        ? `${config.public_url}/share/p/${p.id}`
        : null,
  }));
};
