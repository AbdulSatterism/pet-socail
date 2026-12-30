import { logger } from '@/shared/logger';
import { prisma } from '@/util/db';

// For an admin who lost the phone: npm run admin:reset-totp -- admin@example.com
// The next login shows a new QR code.
const email = process.argv[2]?.toLowerCase();
if (!email) throw new Error('Give the email of the admin');
const admin = await prisma.adminUser.update({
  where: { email },
  data: { totpSecretEnc: null },
});
await prisma.adminAuditLog.create({
  data: {
    adminId: admin.id,
    action: 'ADMIN_TOTP_RESET',
    after: { by: 'command line' },
  },
});
logger.info('Two-step login is reset. The next login shows a new QR code.');
await prisma.$disconnect();
