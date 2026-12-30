import { type Prisma, prisma, type User, type UserStatus } from '@/util/db';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { SessionService } from '../auth/session.service';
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
  const contains = { contains: q, mode: 'insensitive' } as const;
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

type Change = {
  action: 'SUSPEND' | 'RESTORE';
  from: UserStatus;
  to: UserStatus;
  until: Date | null;
  reason: string;
};

const changeStatus = async (id: string, actor: AdminActor, change: Change) => {
  await prisma.$transaction(async tx => {
    // `from` in the WHERE keeps two admins from doing the same thing twice.
    const { count } = await tx.user.updateMany({
      where: { id, status: change.from },
      data: { status: change.to, suspendedUntil: change.until },
    });
    if (!count) {
      if (!(await tx.user.count({ where: { id } })))
        throw new AppError(404, 'User not found');
      throw new AppError(
        409,
        'The status of this user does not allow it',
        'WRONG_STATUS',
      );
    }
    await tx.moderationAction.create({
      data: {
        adminId: actor.id,
        userId: id,
        target: 'USER',
        targetId: id,
        action: change.action,
        reason: change.reason,
        until: change.until,
      },
    });
    await audit(tx, actor, {
      action: `USER_${change.action}`,
      target: 'USER',
      targetId: id,
      before: { status: change.from },
      after: {
        status: change.to,
        until: change.until?.toISOString() ?? null,
        reason: change.reason,
      },
    });
  });
};

/** Without `days` it lasts until an admin restores the account. */
const suspend = async (
  id: string,
  actor: AdminActor,
  { reason, days }: { reason: string; days?: number },
) => {
  const until = days ? new Date(Date.now() + days * 86_400_000) : null;
  await changeStatus(id, actor, {
    action: 'SUSPEND',
    from: 'ACTIVE',
    to: 'SUSPENDED',
    until,
    reason,
  });
  await SessionService.revokeAll(id);
  return get(id);
};

const restore = async (
  id: string,
  actor: AdminActor,
  { reason }: { reason: string },
) => {
  await changeStatus(id, actor, {
    action: 'RESTORE',
    from: 'SUSPENDED',
    to: 'ACTIVE',
    until: null,
    reason,
  });
  return get(id);
};

export const AdminUsersService = { get, list, restore, suspend };
