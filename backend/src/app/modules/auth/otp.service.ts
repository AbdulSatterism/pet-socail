import { randomInt } from 'node:crypto';
import { emailQueue } from '@/queues';
import type { EmailJob } from '@/shared/emailTemplate';
import { keyedHash, safeEqual } from '@/util/crypto';
import { OtpPurpose, prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { getSetting } from '@/util/settings';
import AppError from '../../errors/AppError';
import { useLimit } from '../../middlewares/rateLimit';

const LIFETIME_MINUTES = 10;
const MAX_ATTEMPTS = 5;
export const RESEND_SECONDS = 60;

const hashCode = (email: string, purpose: OtpPurpose, code: string) =>
  keyedHash(`${purpose}:${email}:${code}`);

/**
 * Makes a new code, which replaces older ones. `emailFor` picks the email to send;
 * null sends nothing. The caller answers the same either way, and a row is always
 * stored, so nobody can find out which emails have an account.
 */
const issue = async (
  email: string,
  purpose: OtpPurpose,
  ip: string,
  emailFor: (code: string) => EmailJob | null,
) => {
  const cooldown = `otp:wait:${purpose}:${email}`;
  if (!(await redis.set(cooldown, '1', 'EX', RESEND_SECONDS, 'NX'))) {
    throw new AppError(
      429,
      'Wait before asking for another code',
      'RESEND_TOO_SOON',
      {
        retryAfterSeconds: Math.max(await redis.ttl(cooldown), 1),
      },
    );
  }
  await useLimit(
    'otp-email',
    email,
    await getSetting('otp.maxPerHourPerEmail'),
    3600,
  );
  await useLimit('otp-ip', ip, await getSetting('otp.maxPerHourPerIp'), 3600);

  const code = String(randomInt(1_000_000)).padStart(6, '0');
  await prisma.otpCode.create({
    data: {
      email,
      purpose,
      codeHash: hashCode(email, purpose, code),
      expiresAt: new Date(Date.now() + LIFETIME_MINUTES * 60_000),
    },
  });
  const job = emailFor(code);
  if (job) await emailQueue.add(job.template, job);
  return { resendAfterSeconds: RESEND_SECONDS };
};

/** Checks the newest code. A correct code works once; five wrong tries end it. */
const verify = async (email: string, purpose: OtpPurpose, code: string) => {
  const expired = () =>
    new AppError(
      400,
      'This code no longer works. Ask for a new one.',
      'CODE_EXPIRED',
    );

  const latest = await prisma.otpCode.findFirst({
    where: { email, purpose },
    orderBy: { createdAt: 'desc' },
  });
  if (!latest) throw expired();

  // Counting inside the WHERE stops parallel guesses from getting extra tries.
  const usable = {
    id: latest.id,
    consumedAt: null,
    expiresAt: { gt: new Date() },
    attempts: { lt: MAX_ATTEMPTS },
  };
  const counted = await prisma.otpCode.updateMany({
    where: usable,
    data: { attempts: { increment: 1 } },
  });
  if (!counted.count) throw expired();

  if (!safeEqual(latest.codeHash, hashCode(email, purpose, code))) {
    throw new AppError(400, 'This code is not right', 'CODE_INVALID', {
      attemptsLeft: Math.max(MAX_ATTEMPTS - latest.attempts - 1, 0),
    });
  }
  const consumed = await prisma.otpCode.updateMany({
    where: { id: latest.id, consumedAt: null },
    data: { consumedAt: new Date() },
  });
  if (!consumed.count) throw expired();
};

export const OtpService = { issue, verify };
