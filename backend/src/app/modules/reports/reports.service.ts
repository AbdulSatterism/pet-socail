import { Prisma, prisma, type ReportReason } from '@/util/db';
import AppError from '../../errors/AppError';
import { visibilityFilter } from '../profiles/visibility';

type Input = {
  target: 'PROFILE';
  targetId: string;
  reason: ReportReason;
  details?: string;
};

/** One report per person and target. Reporting again after a decision opens it again. */
const create = async (
  reporterId: string,
  { target, targetId, reason, details }: Input,
) => {
  const profile = await prisma.profile.findFirst({
    where: { AND: [{ id: targetId }, visibilityFilter(reporterId)] },
  });
  if (!profile) throw new AppError(404, 'Profile not found');
  if (profile.ownerId === reporterId) {
    throw new AppError(400, 'This is your own profile', 'OWN_PROFILE');
  }
  try {
    await prisma.report.create({
      data: { reporterId, target, targetId, reason, details },
    });
  } catch (err) {
    if (
      !(
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      )
    )
      throw err;
    await prisma.report.updateMany({
      where: {
        reporterId,
        target,
        targetId,
        status: { in: ['ACTIONED', 'DISMISSED'] },
      },
      data: {
        reason,
        details: details ?? null,
        status: 'OPEN',
        assignedToId: null,
        resolvedAt: null,
        createdAt: new Date(),
      },
    });
  }
};

export const ReportsService = { create };
