import {
  Prisma,
  prisma,
  type Report,
  type ReportReason,
  type ReportStatus,
} from '@/util/db';
import { fileUrl } from '@/util/storage';
import AppError from '../../errors/AppError';
import { setHidden } from './adminProfiles.service';
import { afterSanction, applySanction } from './adminUsers.service';
import { type AdminActor, audit } from './audit';

/** 1 is worst. Cruelty and wildlife must be handled within 24 hours. */
const SEVERITY: Record<ReportReason, number> = {
  ANIMAL_CRUELTY: 1,
  ILLEGAL_WILDLIFE: 1,
  NUDITY_OR_VIOLENCE: 2,
  HARASSMENT: 2,
  SCAM: 2,
  IMPERSONATION: 3,
  SPAM: 3,
  OTHER: 3,
};
const severitySql = Prisma.sql`CASE reason::text ${Prisma.join(
  Object.entries(SEVERITY).map(
    ([reason, n]) => Prisma.sql`WHEN ${reason} THEN ${n}::int`,
  ),
  ' ',
)} END`;

type ListQuery = {
  status: ReportStatus;
  reason?: ReportReason;
  page: number;
  pageSize: number;
};

const targetsOf = async (reports: Report[]) => {
  const profiles = await prisma.profile.findMany({
    where: {
      id: {
        in: reports.filter(r => r.target === 'PROFILE').map(r => r.targetId),
      },
    },
    include: {
      owner: {
        select: { id: true, email: true, fullName: true, status: true },
      },
    },
  });
  return (report: Report) => {
    const p = profiles.find(profile => profile.id === report.targetId);
    return (
      p && {
        name: p.name,
        handle: p.handle,
        avatarUrl: fileUrl(p.avatarKey),
        text: p.bio,
        hidden: Boolean(p.hiddenAt),
        owner: p.owner,
      }
    );
  };
};
type Target = Awaited<ReturnType<typeof targetsOf>>;

const toRow = (r: Report, target: Target) => ({
  id: r.id,
  target: r.target,
  targetId: r.targetId,
  reason: r.reason,
  severity: SEVERITY[r.reason],
  details: r.details,
  status: r.status,
  createdAt: r.createdAt.toISOString(),
  resolvedAt: r.resolvedAt?.toISOString() ?? null,
  /** Null when it was deleted meanwhile. */
  preview: target(r) ?? null,
});

const list = async ({ status, reason, page, pageSize }: ListQuery) => {
  const where = Prisma.sql`status = ${status}::"ReportStatus"
    ${reason ? Prisma.sql`AND reason = ${reason}::"ReportReason"` : Prisma.empty}`;
  const order =
    status === 'OPEN' || status === 'IN_REVIEW'
      ? Prisma.sql`${severitySql}, "createdAt", id`
      : Prisma.sql`"resolvedAt" DESC, id`;
  const total = await prisma.report.count({ where: { status, reason } });
  const ids = await prisma.$queryRaw<{ id: string }[]>`
    SELECT id FROM "Report" WHERE ${where} ORDER BY ${order}
    LIMIT ${pageSize} OFFSET ${(page - 1) * pageSize}`;
  const found = await prisma.report.findMany({
    where: { id: { in: ids.map(r => r.id) } },
  });
  const target = await targetsOf(found);
  return {
    reports: ids.flatMap(({ id }) =>
      found.filter(r => r.id === id).map(r => toRow(r, target)),
    ),
    meta: { page, pageSize, total },
  };
};

const get = async (id: string) => {
  const report = await prisma.report.findUnique({
    where: { id },
    include: {
      reporter: { select: { id: true, email: true, fullName: true } },
      assignedTo: { select: { name: true } },
    },
  });
  if (!report) throw new AppError(404, 'Report not found');
  const others = await prisma.report.count({
    where: {
      target: report.target,
      targetId: report.targetId,
      id: { not: id },
    },
  });
  return {
    ...toRow(report, await targetsOf([report])),
    reporter: report.reporter,
    resolvedBy: report.assignedTo?.name ?? null,
    otherReports: others,
  };
};

export type Decision = 'DISMISS' | 'WARN' | 'HIDE' | 'SUSPEND' | 'BAN';

/** One decision closes every open report about the same thing. */
const resolve = async (
  id: string,
  actor: AdminActor,
  {
    decision,
    reason,
    days,
  }: { decision: Decision; reason: string; days?: number },
) => {
  const report = await prisma.report.findUnique({ where: { id } });
  if (!report) throw new AppError(404, 'Report not found');
  const profile = await prisma.profile.findUnique({
    where: { id: report.targetId },
  });
  if (!profile && decision !== 'DISMISS') {
    throw new AppError(409, 'The reported profile is gone', 'TARGET_GONE');
  }

  await prisma.$transaction(async tx => {
    const { count } = await tx.report.updateMany({
      where: {
        target: report.target,
        targetId: report.targetId,
        status: { in: ['OPEN', 'IN_REVIEW'] },
      },
      data: {
        status: decision === 'DISMISS' ? 'DISMISSED' : 'ACTIONED',
        assignedToId: actor.id,
        resolvedAt: new Date(),
      },
    });
    if (!count)
      throw new AppError(
        409,
        'This report was handled already',
        'WRONG_STATUS',
      );
    if (profile && decision === 'HIDE')
      await setHidden(tx, profile.id, actor, true, reason);
    else if (profile && decision !== 'DISMISS' && decision !== 'HIDE') {
      await applySanction(tx, profile.ownerId, actor, decision, {
        reason,
        days,
      });
    }
    await audit(tx, actor, {
      action: 'REPORT_RESOLVE',
      target: 'REPORT',
      targetId: id,
      after: { decision, reason, reports: count },
    });
  });
  if (profile && decision !== 'DISMISS' && decision !== 'HIDE') {
    await afterSanction(profile.ownerId, decision, reason);
  }
  return get(id);
};

export const AdminReportsService = { get, list, resolve };
