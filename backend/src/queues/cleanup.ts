import { repairCounters } from '@/app/modules/social/counters';
import { DeletionService } from '@/app/modules/users/deletion.service';
import { prisma } from '@/util/db';
import { storage } from '@/util/storage';

const HOUR = 3_600_000;

/** Runs every night: removes used-up codes, ended sessions, unfinished uploads
 * and accounts after their wait, and corrects the counters. */
export const cleanup = async (now = Date.now()) => {
  const dayAgo = new Date(now - 24 * HOUR);
  await prisma.otpCode.deleteMany({ where: { createdAt: { lt: dayAgo } } });
  // Revoked rows stay until they expire, because they reveal a stolen token.
  await prisma.session.deleteMany({
    where: { expiresAt: { lt: new Date(now) } },
  });

  const stale = await prisma.media.findMany({
    where: {
      status: { in: ['UPLOADING', 'PROCESSING', 'FAILED'] },
      createdAt: { lt: dayAgo },
    },
    select: { id: true, key: true },
  });
  await DeletionService.purge(new Date(now));
  await repairCounters();

  for (const { id, key } of stale) {
    await storage.remove('private', key);
    await prisma.media.delete({ where: { id } });
  }
};
