import { MediaService } from '@/app/modules/media/media.service';
import { repairCounters } from '@/app/modules/social/counters';
import { DeletionService } from '@/app/modules/users/deletion.service';
import { prisma } from '@/util/db';
import { getSetting } from '@/util/settings';

const HOUR = 3_600_000;
const DAY = 24 * HOUR;

/** Deleted posts after some weeks, and stories a day after they ended. */
const purgeContent = async (now: number) => {
  const days = await getSetting('content.purgeDays');
  const underReview = await prisma.report.findMany({
    where: {
      target: { in: ['POST', 'STORY'] },
      status: { in: ['OPEN', 'IN_REVIEW'] },
    },
    select: { targetId: true },
  });
  const notIn = underReview.map(r => r.targetId);
  const posts = await prisma.post.findMany({
    where: {
      id: { notIn },
      status: 'DELETED',
      deletedAt: { lt: new Date(now - days * DAY) },
    },
    include: { media: true },
  });
  const stories = await prisma.story.findMany({
    where: { id: { notIn }, expiresAt: { lt: new Date(now - DAY) } },
    include: { media: true },
  });
  // Files first: the row is what a stopped job needs to continue the next night.
  await MediaService.destroy([...posts, ...stories].flatMap(c => c.media));
  await prisma.post.deleteMany({ where: { id: { in: posts.map(p => p.id) } } });
  await prisma.story.deleteMany({
    where: { id: { in: stories.map(s => s.id) } },
  });
};

/** Chats whose other side is gone, old news, and phones that were not used for months. */
const purgeMessages = async (now: number) => {
  const empty = await prisma.$queryRaw<{ id: string }[]>`
    SELECT c.id FROM "Conversation" c
    WHERE (SELECT count(*) FROM "ConversationMember" m WHERE m."conversationId" = c.id) < 2`;
  const ids = { in: empty.map(c => c.id) };
  await MediaService.destroy(
    await prisma.media.findMany({
      where: { message: { conversationId: ids } },
    }),
  );
  await prisma.conversation.deleteMany({ where: { id: ids } });

  const days = await getSetting('notification.keepDays');
  await prisma.notification.deleteMany({
    where: { createdAt: { lt: new Date(now - days * DAY) } },
  });
  await prisma.deviceToken.deleteMany({
    where: { updatedAt: { lt: new Date(now - 270 * DAY) } },
  });
};

/** Uploads that never finished, and finished ones that nothing uses. */
const purgeUploads = async (now: number) => {
  await MediaService.destroy(
    await prisma.media.findMany({
      where: {
        status: { in: ['UPLOADING', 'PROCESSING', 'FAILED'] },
        createdAt: { lt: new Date(now - DAY) },
      },
    }),
  );
  const unused = await prisma.$queryRaw<{ id: string }[]>`
    SELECT m.id FROM "Media" m
    WHERE m.status = 'READY' AND m."createdAt" < ${new Date(now - 7 * DAY)}
      AND num_nonnulls(m."postId", m."storyId", m."listingId", m."eventId", m."messageId") = 0
      AND NOT EXISTS (SELECT 1 FROM "User" u WHERE u."avatarKey" = m."thumbKey")
      AND NOT EXISTS (SELECT 1 FROM "Profile" p WHERE p."avatarKey" = m."thumbKey")`;
  await MediaService.destroy(
    await prisma.media.findMany({
      where: { id: { in: unused.map(m => m.id) } },
    }),
  );
};

/** Runs every night: removes what is over and corrects the counters. */
export const cleanup = async (now = Date.now()) => {
  await prisma.otpCode.deleteMany({
    where: { createdAt: { lt: new Date(now - DAY) } },
  });
  // Revoked rows stay until they expire, because they reveal a stolen token.
  await prisma.session.deleteMany({
    where: { expiresAt: { lt: new Date(now) } },
  });
  await DeletionService.purge(new Date(now));
  await purgeContent(now);
  await purgeMessages(now);
  await purgeUploads(now);
  await repairCounters();
};
