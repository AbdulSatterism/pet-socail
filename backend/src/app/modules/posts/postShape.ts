import { z } from 'zod';
import config from '@/config';
import {
  type Media,
  MediaStatus,
  type Post,
  PostKind,
  prisma,
  Visibility,
} from '@/util/db';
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
/** A reel's video. `url` and `poster` are null until processing finishes. */
export const videoSchema = z.object({
  mediaId: z.uuid(),
  status: z.enum(MediaStatus),
  url: z.string().nullable(),
  poster: z.string().nullable(),
  width: z.number().int().nullable(),
  height: z.number().int().nullable(),
  durationMs: z.number().int().nullable(),
});
export const postSchema = z.object({
  id: z.uuid(),
  kind: z.enum(PostKind),
  author: summarySchema,
  caption: z.string().nullable(),
  visibility: z.enum(Visibility),
  commentsLocked: z.boolean(),
  pictures: z.array(pictureSchema),
  /** Set for a reel, null for a picture post. */
  video: videoSchema.nullable(),
  reactionCount: z.number().int(),
  commentCount: z.number().int(),
  viewCount: z.number().int(),
  pawed: z.boolean(),
  saved: z.boolean(),
  /** Null while a reel's video is still processing. */
  publishedAt: z.iso.datetime().nullable(),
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

export const toVideo = (m: Media) => ({
  mediaId: m.id,
  status: m.status,
  url: m.status === 'READY' ? fileUrl(m.playbackKey) : null,
  poster: fileUrl(m.thumbKey),
  width: m.width,
  height: m.height,
  durationMs: m.durationMs,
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
  return posts.map(p => {
    const video = p.media.find(m => m.type === 'VIDEO');
    return {
      id: p.id,
      kind: p.kind,
      author: summaries.find(s => s.id === p.authorId)!,
      caption: p.caption,
      visibility: p.visibility,
      commentsLocked: p.commentsLocked,
      pictures: p.media.filter(m => m.type === 'IMAGE').map(toPicture),
      video: video ? toVideo(video) : null,
      reactionCount: p.reactionCount,
      commentCount: p.commentCount,
      viewCount: p.viewCount,
      pawed: paws.some(r => r.postId === p.id),
      saved: saves.some(s => s.postId === p.id),
      publishedAt: p.publishedAt?.toISOString() ?? null,
      edited: Boolean(p.editedAt),
      shareUrl:
        p.visibility === 'PUBLIC' && !p.author.isPrivate
          ? `${config.public_url}/share/p/${p.id}`
          : null,
    };
  });
};
