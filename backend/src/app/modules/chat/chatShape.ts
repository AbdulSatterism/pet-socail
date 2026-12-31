import { z } from 'zod';
import { type Media, type Message, MessageType, prisma } from '@/util/db';
import { fileUrl } from '@/util/storage';
import type { Actor } from '../../middlewares/actAs';
import { pictureSchema, toPicture } from '../posts/postShape';
import { visiblePosts, visibleStories } from '../posts/visiblePosts';

const cardSchema = z.object({
  id: z.uuid(),
  authorName: z.string(),
  authorAvatarUrl: z.string().nullable(),
  text: z.string().nullable(),
  thumbUrl: z.string().nullable(),
});
export const messageSchema = z.object({
  id: z.uuid(),
  /** Made by the phone that sent it. */
  clientId: z.string(),
  conversationId: z.uuid(),
  senderId: z.uuid(),
  type: z.enum(MessageType),
  body: z.string().nullable(),
  picture: pictureSchema.nullable(),
  /** The shared post, or the story that was answered. Null when this reader may not see it. */
  card: cardSchema.nullable(),
  /** Taken away by a moderator. */
  removed: z.boolean(),
  createdAt: z.iso.datetime(),
});
export type ChatMessage = z.infer<typeof messageSchema>;
export type FullMessage = Message & { media: Media[] };

/** Cards depend on the reader: a post for friends stays closed for others in the chat too. */
export const toMessages = async (
  actor: Actor,
  messages: FullMessage[],
): Promise<ChatMessage[]> => {
  const refs = (type: MessageType) => ({
    in: messages.flatMap(m => (m.type === type && m.refId ? [m.refId] : [])),
  });
  const include = {
    author: true,
    media: { orderBy: { position: 'asc' }, take: 1 },
  } as const;
  const [posts, stories] = await Promise.all([
    prisma.post.findMany({
      where: { AND: [{ id: refs('POST') }, visiblePosts(actor)] },
      include,
    }),
    prisma.story.findMany({
      where: { AND: [{ id: refs('STORY_REPLY') }, visibleStories(actor)] },
      include,
    }),
  ]);
  const cards = new Map(
    [...posts, ...stories].map(c => [
      c.id,
      {
        id: c.id,
        authorName: c.author.name,
        authorAvatarUrl: fileUrl(c.author.avatarKey),
        text: c.caption,
        thumbUrl: fileUrl(c.media[0]?.thumbKey ?? c.media[0]?.key),
      },
    ]),
  );
  return messages.map(m => {
    const removed = Boolean(m.deletedAt);
    return {
      id: m.id,
      clientId: m.clientId,
      conversationId: m.conversationId,
      senderId: m.senderId,
      type: m.type,
      body: removed ? null : m.body,
      picture: removed || !m.media[0] ? null : toPicture(m.media[0]),
      card: removed ? null : (m.refId && cards.get(m.refId)) || null,
      removed,
      createdAt: m.createdAt.toISOString(),
    };
  });
};
