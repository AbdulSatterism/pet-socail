import {
  Prisma,
  prisma,
  type Report,
  type ReportReason,
  type ReportStatus,
} from '@/util/db';
import AppError from '../../errors/AppError';
import {
  type HideTarget,
  previewsOf,
  setTargetHidden,
  tellAuthor,
} from './adminContent.service';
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

type Previews = Awaited<ReturnType<typeof previewsOf>>;

const toRow = (r: Report, previews: Previews) => ({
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
  preview: previews.get(r.targetId) ?? null,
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
  const previews = await previewsOf(found);
  return {
    reports: ids.flatMap(({ id }) =>
      found.filter(r => r.id === id).map(r => toRow(r, previews)),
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
    ...toRow(report, await previewsOf([report])),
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
  const preview = (await previewsOf([report])).get(report.targetId);
  if (!preview && decision !== 'DISMISS') {
    throw new AppError(409, 'The reported thing is gone', 'TARGET_GONE');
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
    if (preview && decision === 'HIDE') {
      const target = report.target as HideTarget;
      await setTargetHidden(tx, target, report.targetId, actor, true, reason);
    } else if (preview && decision !== 'DISMISS' && decision !== 'HIDE') {
      const input = { reason, days };
      await applySanction(tx, preview.owner.id, actor, decision, input);
    }
    await audit(tx, actor, {
      action: 'REPORT_RESOLVE',
      target: 'REPORT',
      targetId: id,
      after: { decision, reason, reports: count },
    });
  });
  if (preview && decision === 'HIDE') {
    const target = report.target as HideTarget;
    await tellAuthor(target, report.targetId, preview.profileId);
  }
  if (preview && decision !== 'DISMISS' && decision !== 'HIDE') {
    await afterSanction(preview.owner.id, decision, reason);
  }
  return get(id);
};

export const AdminReportsService = { get, list, resolve };
