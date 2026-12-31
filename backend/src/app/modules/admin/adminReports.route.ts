import express from 'express';
import { z } from 'zod';
import { document, pageMeta } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import {
  ReportReason,
  ReportStatus,
  ReportTarget,
  UserStatus,
} from '@/util/db';
import adminAuth, { currentAdmin } from '../../middlewares/adminAuth';
import { AdminReportsService } from './adminReports.service';

const listQuery = z.object({
  status: z.enum(ReportStatus).default('OPEN'),
  reason: z.enum(ReportReason).optional(),
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
});
const idParams = z.object({ id: z.uuid() });
const resolveSchema = z.object({
  decision: z.enum(['DISMISS', 'WARN', 'HIDE', 'SUSPEND', 'BAN']),
  reason: z.string().trim().min(3).max(500),
  days: z.number().int().min(1).max(365).optional(),
});

const person = z.object({
  id: z.uuid(),
  email: z.string(),
  fullName: z.string().nullable(),
});
const row = z.object({
  id: z.uuid(),
  target: z.enum(ReportTarget),
  targetId: z.uuid(),
  reason: z.enum(ReportReason),
  severity: z.number().int(),
  details: z.string().nullable(),
  status: z.enum(ReportStatus),
  createdAt: z.string(),
  resolvedAt: z.string().nullable(),
  preview: z
    .object({
      name: z.string(),
      handle: z.string(),
      avatarUrl: z.string().nullable(),
      text: z.string().nullable(),
      hidden: z.boolean(),
      owner: person.extend({ status: z.enum(UserStatus) }),
    })
    .nullable(),
});
const detail = row.extend({
  reporter: person,
  resolvedBy: z.string().nullable(),
  otherReports: z.number().int(),
});

const shared = { tag: 'Admin reports', auth: 'admin' as const };
document({
  ...shared,
  method: 'get',
  path: '/admin/reports',
  summary: 'Queue: worst first, then oldest first',
  query: listQuery,
  data: z.array(row),
  meta: pageMeta,
});
document({
  ...shared,
  method: 'get',
  path: '/admin/reports/:id',
  summary: 'One report',
  params: idParams,
  data: detail,
  errors: { 404: 'Not found' },
});
document({
  ...shared,
  method: 'post',
  path: '/admin/reports/:id/resolve',
  summary: 'Decide. Closes every open report about the same thing',
  params: idParams,
  body: resolveSchema,
  data: detail,
  errors: { 403: 'Role not allowed', 409: 'WRONG_STATUS or TARGET_GONE' },
});

const router = express.Router();
const canRead = adminAuth('MODERATOR', 'SUPPORT');

router.get('/', canRead, async (req, res) => {
  const { reports, meta } = await AdminReportsService.list(
    listQuery.parse(req.query),
  );
  respond(res, reports, { meta });
});
router.get('/:id', canRead, async (req, res) => {
  respond(res, await AdminReportsService.get(idParams.parse(req.params).id));
});
router.post('/:id/resolve', adminAuth('MODERATOR'), async (req, res) => {
  const { id } = idParams.parse(req.params);
  const input = resolveSchema.parse(req.body);
  respond(
    res,
    await AdminReportsService.resolve(id, currentAdmin(req, res), input),
  );
});

export const AdminReportsRoutes = router;
