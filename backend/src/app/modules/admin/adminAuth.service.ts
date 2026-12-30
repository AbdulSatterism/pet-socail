import argon2 from 'argon2';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { type AdminUser, prisma } from '@/util/db';
import AppError from '../../errors/AppError';

export const ADMIN_SESSION_HOURS = 8;

const toPublic = ({ id, email, name, role }: AdminUser) => ({ id, email, name, role });
export type PublicAdmin = ReturnType<typeof toPublic>;

// Checked when the email is unknown, so both failures take the same time.
const dummyHash = argon2.hash('no-such-admin');

const login = async (input: { email: string; password: string }, ip?: string) => {
  const admin = await prisma.adminUser.findUnique({ where: { email: input.email } });
  const passwordOk = await argon2.verify(
    admin?.passwordHash ?? (await dummyHash),
    input.password,
  );
  if (!admin || !passwordOk || !admin.isActive) {
    throw new AppError(401, 'Email or password is wrong', 'INVALID_CREDENTIALS');
  }

  await prisma.$transaction([
    prisma.adminUser.update({
      where: { id: admin.id },
      data: { lastLoginAt: new Date() },
    }),
    prisma.adminAuditLog.create({
      data: { adminId: admin.id, action: 'ADMIN_LOGIN', ip },
    }),
  ]);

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
  const admin = id ? await prisma.adminUser.findUnique({ where: { id } }) : null;
  if (!admin?.isActive) throw new AppError(401, 'Please log in');
  return toPublic(admin);
};

export const AdminAuthService = { login, fromToken };
