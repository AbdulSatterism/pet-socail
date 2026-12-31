import { emailQueue } from '@/queues';
import { type Prisma, prisma, type User, type UserStatus } from '@/util/db';
import { likeText } from '@/util/paging';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { SessionService } from '../auth/session.service';
import { notify } from '../notifications/notify';
import { type AdminActor, audit } from './audit';

type ListQuery = {
  q?: string;
  status?: UserStatus;
  page: number;
  pageSize: number;
};

const cityName = { select: { name: true } } as const;
const alive = { where: { deletedAt: null } } as const;

const toRow = (
  user: User & { city: { name: string } | null; area: { name: string } | null },
) => ({
  id: user.id,
  email: user.email,
  fullName: user.fullName,
  avatarUrl: fileUrl(user.avatarKey),
  city: user.city?.name ?? null,
  area: user.area?.name ?? null,
  status: user.status,
  suspendedUntil: user.suspendedUntil?.toISOString() ?? null,
  createdAt: user.createdAt.toISOString(),
});

const list = async ({ q, status, page, pageSize }: ListQuery) => {
  const contains = { contains: q && likeText(q), mode: 'insensitive' } as const;
  const where: Prisma.UserWhereInput = {
    status,
    ...(q && {
      OR: [
        { email: contains },
        { fullName: contains },
        {
          profiles: {
            some: { OR: [{ name: contains }, { handle: contains }] },
          },
        },
      ],
    }),
  };
  const [total, users] = await prisma.$transaction([
    prisma.user.count({ where }),
    prisma.user.findMany({
      where,
      include: {
        city: cityName,
        area: cityName,
        _count: { select: { profiles: alive } },
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      skip: (page - 1) * pageSize,
      take: pageSize,
    }),
  ]);
  return {
    users: users.map(u => ({ ...toRow(u), petCount: u._count.profiles })),
    meta: { page, pageSize, total },
  };
};

const get = async (id: string) => {
  const user = await prisma.user.findUnique({
    where: { id },
    include: {
      city: cityName,
      area: cityName,
      profiles: { ...alive, orderBy: { createdAt: 'asc' } },
      sanctions: {
        include: { admin: { select: { name: true } } },
        orderBy: { createdAt: 'desc' },
        take: 50,
      },
    },
  });
  if (!user) throw new AppError(404, 'User not found');
  const sessions = await SessionService.list(id);
  return {
    ...toRow(user),
    bio: user.bio,
    emailVerified: Boolean(user.emailVerifiedAt),
    loginMethods: [
      ...(user.passwordHash ? ['PASSWORD' as const] : []),
      ...(user.googleId ? ['GOOGLE' as const] : []),
    ],
    pets: user.profiles.map(p => ({
      id: p.id,
      name: p.name,
      handle: p.handle,
      avatarUrl: fileUrl(p.avatarKey),
      species: p.species,
      breed: p.breed,
      isPrimary: p.isPrimary,
    })),
    sessions: sessions.map(({ current: _current, ...session }) => session),
    sanctions: user.sanctions.map(s => ({
      id: s.id,
      action: s.action,
      reason: s.reason,
      until: s.until?.toISOString() ?? null,
      createdAt: s.createdAt.toISOString(),
      adminName: s.admin.name,
    })),
  };
};

type Tx = Prisma.TransactionClient;
type Sanction = 'WARN' | 'SUSPEND' | 'BAN' | 'RESTORE';

/** Which status each action may start from, and where it leads. */
const RULES: Record<Sanction, { from: UserStatus[]; to?: UserStatus }> = {
  WARN: { from: ['ACTIVE', 'SUSPENDED'] },
  SUSPEND: { from: ['ACTIVE'], to: 'SUSPENDED' },
  BAN: { from: ['ACTIVE', 'SUSPENDED', 'PENDING_DELETION'], to: 'BANNED' },
  RESTORE: { from: ['SUSPENDED', 'BANNED'], to: 'ACTIVE' },
};
export type SanctionInput = { reason: string; days?: number };

/** Changes the database only. Call `afterSanction` when the transaction is done. */
export const applySanction = async (
  tx: Tx,
  userId: string,
  actor: AdminActor,
  action: Sanction,
  { reason, days }: SanctionInput,
) => {
  const { from, to } = RULES[action];
  const until =
    action === 'SUSPEND' && days
      ? new Date(Date.now() + days * 86_400_000)
      : null;
  const before = await tx.user.findUnique({ where: { id: userId } });
  if (!before) throw new AppError(404, 'User not found');
  // The status in the WHERE keeps two admins from doing the same thing twice.
  const { count } = await tx.user.updateMany({
    where: { id: userId, status: { in: from } },
    data: to ? { status: to, suspendedUntil: until, deleteAfter: null } : {},
  });
  if (!count) {
    throw new AppError(
      409,
      'The status of this user does not allow it',
      'WRONG_STATUS',
    );
  }
  await tx.moderationAction.create({
    data: {
      adminId: actor.id,
      userId,
      target: 'USER',
      targetId: userId,
      action,
      reason,
      until,
    },
  });
  await audit(tx, actor, {
    action: `USER_${action}`,
    target: 'USER',
    targetId: userId,
    before: { status: before.status },
    after: {
      status: to ?? before.status,
      until: until?.toISOString() ?? null,
      reason,
    },
  });
};

export const afterSanction = async (
  userId: string,
  action: Sanction,
  reason: string,
) => {
  if (action === 'SUSPEND' || action === 'BAN')
    await SessionService.revokeAll(userId);
  if (action === 'WARN') {
    const { email } = await prisma.user.findUniqueOrThrow({
      where: { id: userId },
    });
    await emailQueue.add('warning', {
      template: 'warning',
      to: email,
      message: reason,
    });
    const profile = await prisma.profile.findFirst({
      where: { ownerId: userId, deletedAt: null },
      orderBy: { isPrimary: 'desc' },
    });
    if (profile) {
      await notify({
        type: 'MODERATION',
        toProfileId: profile.id,
        title: 'A warning from our moderators',
        body: reason,
        group: `warning:${Date.now()}`,
      });
    }
  }
};

const sanction = async (
  id: string,
  actor: AdminActor,
  action: Sanction,
  input: SanctionInput,
) => {
  await prisma.$transaction(tx => applySanction(tx, id, actor, action, input));
  await afterSanction(id, action, input.reason);
  return get(id);
};

export const AdminUsersService = { get, list, sanction };
