import express from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import requireUser, { currentAuth } from '../../middlewares/auth';
import rateLimit from '../../middlewares/rateLimit';
import { IMAGE_MAX_BYTES, MediaService } from './media.service';

const presignSchema = z.object({
  type: z.literal('IMAGE'),
  sizeBytes: z.number().int().positive().max(IMAGE_MAX_BYTES),
});
const idParams = z.object({ id: z.uuid() });
const mediaSchema = z.object({
  id: z.uuid(),
  status: z.enum(['UPLOADING', 'PROCESSING', 'READY', 'FAILED']),
  url: z.string().nullable(),
  thumbUrl: z.string().nullable(),
  width: z.number().int().nullable(),
  height: z.number().int().nullable(),
});

const shared = { tag: 'Media', auth: 'user' as const };
document({
  ...shared,
  method: 'post',
  path: '/media/presign',
  summary: 'Get an address to upload one picture to',
  body: presignSchema,
  data: z.object({
    id: z.uuid(),
    uploadUrl: z.string(),
    method: z.literal('PUT'),
  }),
  status: 201,
});
document({
  ...shared,
  method: 'post',
  path: '/media/:id/complete',
  summary: 'The bytes are sent; start processing',
  params: idParams,
  data: mediaSchema,
  errors: { 409: 'UPLOAD_MISSING' },
});
document({
  ...shared,
  method: 'get',
  path: '/media/:id',
  summary: 'Processing state of an own upload',
  params: idParams,
  data: mediaSchema,
});

const router = express.Router();

router.post(
  '/presign',
  requireUser,
  rateLimit({ name: 'upload', limit: 100, windowSeconds: 3600 }),
  async (req, res) => {
    const { sizeBytes } = presignSchema.parse(req.body);
    respond(
      res,
      await MediaService.presign(currentAuth(res).user.id, sizeBytes),
      { status: 201 },
    );
  },
);
router.put(
  '/:id/upload',
  express.raw({ type: () => true, limit: IMAGE_MAX_BYTES }),
  async (req, res) => {
    const { id } = idParams.parse(req.params);
    await MediaService.receive(id, String(req.query.token ?? ''), req.body);
    res.status(204).end();
  },
);
router.post('/:id/complete', requireUser, async (req, res) => {
  const { id } = idParams.parse(req.params);
  respond(res, await MediaService.complete(currentAuth(res).user.id, id));
});
router.get('/:id', requireUser, async (req, res) => {
  const { id } = idParams.parse(req.params);
  respond(res, await MediaService.get(currentAuth(res).user.id, id));
});

export const MediaRoutes = router;
