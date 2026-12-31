import express from 'express';
import { z } from 'zod';
import { document, pageMeta } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { prisma } from '@/util/db';
import adminAuth from '../../middlewares/adminAuth';
import { MediaService } from '../media/media.service';

const listQuery = z.object({
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
});
const idParams = z.object({ id: z.uuid() });

const failedRow = z.object({
  id: z.uuid(),
  type: z.enum(['IMAGE', 'VIDEO']),
  sizeBytes: z.number().int().nullable(),
  createdAt: z.string(),
  uploader: z.object({
    id: z.uuid(),
    email: z.string(),
    fullName: z.string().nullable(),
  }),
});

const shared = { tag: 'Admin content', auth: 'admin' as const };
document({
  ...shared,
  method: 'get',
  path: '/admin/media/failed',
  summary: 'Uploads whose processing failed, newest first',
  query: listQuery,
  data: z.array(failedRow),
  meta: pageMeta,
});
document({
  ...shared,
  method: 'post',
  path: '/admin/media/:id/retry',
  summary: 'Process a failed upload again',
  params: idParams,
  data: z.object({ id: z.uuid(), status: z.string() }),
  errors: { 404: 'Not found', 409: 'NOT_FAILED or UPLOAD_GONE' },
});

const router = express.Router();

router.get('/failed', adminAuth('MODERATOR', 'SUPPORT'), async (req, res) => {
  const { page, pageSize } = listQuery.parse(req.query);
  const where = { status: 'FAILED' as const };
  const [total, rows] = await Promise.all([
    prisma.media.count({ where }),
    prisma.media.findMany({
      where,
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      skip: (page - 1) * pageSize,
      take: pageSize,
    }),
  ]);
  // Media has no relation to its uploader, so the users are fetched in one more query.
  const uploaders = await prisma.user.findMany({
    where: { id: { in: rows.map(m => m.uploaderId) } },
    select: { id: true, email: true, fullName: true },
  });
  const byId = new Map(uploaders.map(u => [u.id, u]));
  respond(
    res,
    rows.map(m => ({
      id: m.id,
      type: m.type,
      sizeBytes: m.sizeBytes,
      createdAt: m.createdAt.toISOString(),
      uploader: byId.get(m.uploaderId) ?? {
        id: m.uploaderId,
        email: '',
        fullName: null,
      },
    })),
    { meta: { page, pageSize, total } },
  );
});
router.post('/:id/retry', adminAuth('MODERATOR'), async (req, res) => {
  const { id } = idParams.parse(req.params);
  const media = await MediaService.adminRetry(id);
  respond(res, { id: media.id, status: media.status });
});

export const AdminMediaRoutes = router;
