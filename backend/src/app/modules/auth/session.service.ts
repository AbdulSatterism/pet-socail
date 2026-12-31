import { randomUUID } from 'node:crypto';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { realtime } from '@/realtime/emitter';
import { userRoom } from '@/realtime/events';
import { randomToken, sha256 } from '@/util/crypto';
import { type Prisma, prisma, type User } from '@/util/db';
import AppError from '../../errors/AppError';

const ACCESS_LIFETIME = '15m';
const REFRESH_DAYS = 30;

export type Client = { ip?: string; userAgent?: string };
export type Tokens = { accessToken: string; refreshToken: string };
export type Auth = { user: User; familyId: string };

const loggedOut = () => new AppError(401, 'Please log in again');

/** Throws when this account may not be used. A suspension that ran out is lifted. */
const ensureUsable = async (user: User): Promise<User> => {
  switch (user.status) {
    case 'ACTIVE':
    case 'PENDING_DELETION':
      return user;
    case 'SUSPENDED':
      if (user.suspendedUntil && user.suspendedUntil <= new Date()) {
        return prisma.user.update({
          where: { id: user.id },
          data: { status: 'ACTIVE', suspendedUntil: null },
        });
      }
      throw new AppError(
        403,
        'This account is suspended',
        'ACCOUNT_SUSPENDED',
        {
          until: user.suspendedUntil?.toISOString() ?? null,
        },
      );
    case 'BANNED':
      throw new AppError(403, 'This account is closed', 'ACCOUNT_BANNED');
    case 'DELETED':
      throw loggedOut();
  }
};

/** One row per refresh token. All rows of one login share a family. */
const create = async (
  userId: string,
  client: Client,
  familyId: string = randomUUID(),
  db: Prisma.TransactionClient = prisma,
) => {
  const refreshToken = randomToken();
  await db.session.create({
    data: {
      userId,
      familyId,
      refreshTokenHash: sha256(refreshToken),
      ip: client.ip,
      userAgent: client.userAgent?.slice(0, 300),
      expiresAt: new Date(Date.now() + REFRESH_DAYS * 86_400_000),
    },
  });
  const accessToken = jwtHelper.createToken(
    { sub: userId, fam: familyId },
    config.jwt.access_secret,
    ACCESS_LIFETIME,
  );
  return { accessToken, refreshToken } satisfies Tokens;
};

const revokeFamily = (familyId: string) =>
  prisma.session.updateMany({
    where: { familyId, revokedAt: null },
    data: { revokedAt: new Date() },
  });

const refresh = async (
  refreshToken: string,
  client: Client,
): Promise<Tokens> => {
  const session = await prisma.session.findUnique({
    where: { refreshTokenHash: sha256(refreshToken) },
    include: { user: true },
  });
  if (!session) throw loggedOut();
  await ensureUsable(session.user);
  if (session.expiresAt <= new Date()) throw loggedOut();

  // One transaction: a second use at the same moment waits here, then sees the new row too.
  const tokens = await prisma.$transaction(async tx => {
    const { count } = await tx.session.updateMany({
      where: { id: session.id, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    return count ? create(session.userId, client, session.familyId, tx) : null;
  });
  if (!tokens) {
    // An old token came back: it may be stolen, so the whole login ends.
    await revokeFamily(session.familyId);
    throw loggedOut();
  }
  return tokens;
};

/** Ends the live connections of a user on every API process. Other phones connect again. */
const disconnect = (userId: string) =>
  realtime().in(userRoom(userId)).disconnectSockets(true);

const revokeByToken = async (refreshToken: string) => {
  const session = await prisma.session.findUnique({
    where: { refreshTokenHash: sha256(refreshToken) },
  });
  if (!session) return;
  await revokeFamily(session.familyId);
  disconnect(session.userId);
};

const revokeAll = async (userId: string) => {
  await prisma.session.updateMany({
    where: { userId, revokedAt: null },
    data: { revokedAt: new Date() },
  });
  disconnect(userId);
};

/** Reads the database each time, so logout and suspension work at once. */
const authenticate = async (accessToken: string): Promise<Auth> => {
  let userId: unknown;
  let familyId: unknown;
  try {
    ({ sub: userId, fam: familyId } = jwtHelper.verifyToken(
      accessToken,
      config.jwt.access_secret,
    ));
  } catch {
    throw loggedOut();
  }
  if (typeof userId !== 'string' || typeof familyId !== 'string')
    throw loggedOut();

  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) throw loggedOut();
  const usable = await ensureUsable(user);
  const active = await prisma.session.count({
    where: { familyId, userId, revokedAt: null, expiresAt: { gt: new Date() } },
  });
  if (!active) throw loggedOut();
  return { user: usable, familyId };
};

const list = async (userId: string, currentFamily?: string) => {
  const sessions = await prisma.session.findMany({
    where: { userId, revokedAt: null, expiresAt: { gt: new Date() } },
    orderBy: { createdAt: 'desc' },
  });
  return sessions.map(s => ({
    id: s.familyId,
    userAgent: s.userAgent,
    ip: s.ip,
    lastUsedAt: s.createdAt.toISOString(),
    current: s.familyId === currentFamily,
  }));
};

const revokeOwn = async (userId: string, familyId: string) => {
  const { count } = await prisma.session.updateMany({
    where: { userId, familyId, revokedAt: null },
    data: { revokedAt: new Date() },
  });
  if (!count) throw new AppError(404, 'Session not found');
  disconnect(userId);
};

export const SessionService = {
  authenticate,
  create,
  ensureUsable,
  list,
  refresh,
  revokeAll,
  revokeByToken,
  revokeOwn,
};
