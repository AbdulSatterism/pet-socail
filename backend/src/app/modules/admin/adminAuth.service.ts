import argon2 from 'argon2';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { decrypt, encrypt } from '@/util/crypto';
import { type AdminUser, prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { matchTotp, newTotpSecret, totpUrl } from '@/util/totp';
import AppError from '../../errors/AppError';
import { useLimit } from '../../middlewares/rateLimit';
import { audit } from './audit';

export const ADMIN_SESSION_HOURS = 8;
const TOTP_TRIES = 5;

const toPublic = ({ id, email, name, role }: AdminUser) => ({
  id,
  email,
  name,
  role,
});
export type PublicAdmin = ReturnType<typeof toPublic>;

// Checked when the email is unknown, so both failures take the same time.
const dummyHash = argon2.hash('no-such-admin');

/**
 * Step one: the password. It gives a ticket for step two, never a session. An admin
 * without an authenticator app also gets a new secret, which is saved after a correct code.
 */
const login = async (input: { email: string; password: string }) => {
  const admin = await prisma.adminUser.findUnique({
    where: { email: input.email },
  });
  const passwordOk = await argon2.verify(
    admin?.passwordHash ?? (await dummyHash),
    input.password,
  );
  if (!admin || !passwordOk || !admin.isActive) {
    throw new AppError(
      401,
      'Email or password is wrong',
      'INVALID_CREDENTIALS',
    );
  }

  const secret = admin.totpSecretEnc ? null : newTotpSecret();
  // No `sub`, so a ticket is useless as a session cookie.
  const ticket = jwtHelper.createToken(
    {
      purpose: 'admin-totp',
      admin: admin.id,
      ...(secret && { setup: encrypt(secret) }),
    },
    config.jwt.admin_secret,
    '10m',
  );
  return {
    step: secret ? ('TOTP_SETUP' as const) : ('TOTP' as const),
    ticket,
    setup: secret && { secret, url: totpUrl(secret, admin.email) },
  };
};

const readTicket = (ticket: string) => {
  try {
    const claims = jwtHelper.verifyToken(ticket, config.jwt.admin_secret);
    if (claims.purpose === 'admin-totp') {
      return {
        adminId: String(claims.admin),
        setup: claims.setup as string | undefined,
      };
    }
  } catch {
    // handled below
  }
  throw new AppError(
    401,
    'This login took too long. Please start again.',
    'STEP_EXPIRED',
  );
};

/** Step two: the code from the authenticator app. */
const confirmTotp = async (
  input: { ticket: string; code: string },
  ip?: string,
) => {
  const { adminId, setup } = readTicket(input.ticket);
  await useLimit('admin-totp', adminId, TOTP_TRIES, 15 * 60);

  const admin = await prisma.adminUser.findUnique({ where: { id: adminId } });
  if (!admin?.isActive) throw new AppError(401, 'Please log in');
  // A saved secret always wins, so an old set-up ticket cannot replace it.
  const encrypted = admin.totpSecretEnc ?? setup;
  if (!encrypted) throw new AppError(401, 'Please start again', 'STEP_EXPIRED');

  const step = matchTotp(decrypt(encrypted), input.code);
  // Each code works once, even inside its 30 seconds.
  const fresh =
    step !== null &&
    (await redis.set(`admin-totp:${adminId}:${step}`, '1', 'EX', 120, 'NX'));
  if (!fresh) throw new AppError(401, 'This code is not right', 'CODE_INVALID');

  await prisma.$transaction(async tx => {
    if (!admin.totpSecretEnc) {
      const { count } = await tx.adminUser.updateMany({
        where: { id: adminId, totpSecretEnc: null },
        data: { totpSecretEnc: encrypted },
      });
      if (!count) throw new AppError(401, 'Please start again', 'STEP_EXPIRED');
      await audit(tx, { id: adminId, ip }, { action: 'ADMIN_TOTP_SETUP' });
    }
    await tx.adminUser.update({
      where: { id: adminId },
      data: { lastLoginAt: new Date() },
    });
    await audit(tx, { id: adminId, ip }, { action: 'ADMIN_LOGIN' });
  });
  await redis.del(`rl:admin-totp:${adminId}`);

  const token = jwtHelper.createToken(
    { sub: admin.id },
    config.jwt.admin_secret,
    `${ADMIN_SESSION_HOURS}h`,
  );
  return { admin: toPublic(admin), token };
};

/** Reads the admin on every request, so a deactivated account stops at once. */
const fromToken = async (token: string): Promise<PublicAdmin> => {
  let id: string | undefined;
  try {
    id = jwtHelper.verifyToken(token, config.jwt.admin_secret).sub;
  } catch {
    id = undefined;
  }
  const admin = id
    ? await prisma.adminUser.findUnique({ where: { id } })
    : null;
  if (!admin?.isActive) throw new AppError(401, 'Please log in');
  return toPublic(admin);
};

export const AdminAuthService = { confirmTotp, fromToken, login };
