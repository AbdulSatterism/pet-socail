import express from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import requireUser, { currentAuth } from '../../middlewares/auth';
import rateLimit from '../../middlewares/rateLimit';
import { maxBytesFor, MediaService } from './media.service';
import { VIDEO_MAX_DURATION_MS } from './videoLimits';

const presignSchema = z
  .object({
    type: z.enum(['IMAGE', 'VIDEO']),
    sizeBytes: z.number().int().positive(),
  })
  .refine(v => v.sizeBytes <= maxBytesFor(v.type), {
    path: ['sizeBytes'],
    message: 'The file is larger than allowed',
  });
const completeSchema = z.object({
  // Which frame of a video to use as its cover, in milliseconds. Pictures ignore it.
  coverMs: z.number().int().min(0).max(VIDEO_MAX_DURATION_MS).optional(),
});
const idParams = z.object({ id: z.uuid() });
const mediaSchema = z.object({
  id: z.uuid(),
  type: z.enum(['IMAGE', 'VIDEO']),
  status: z.enum(['UPLOADING', 'PROCESSING', 'READY', 'FAILED']),
  url: z.string().nullable(),
  thumbUrl: z.string().nullable(),
  width: z.number().int().nullable(),
  height: z.number().int().nullable(),
  durationMs: z.number().int().nullable(),
});

const shared = { tag: 'Media', auth: 'user' as const };
document({
  ...shared,
  method: 'post',
  path: '/media/presign',
  summary: 'Get an address to upload one picture or video to',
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
  body: completeSchema,
  data: mediaSchema,
  errors: { 409: 'UPLOAD_MISSING' },
});
document({
  ...shared,
  method: 'post',
  path: '/media/:id/retry',
  summary: 'Process a failed upload again',
  params: idParams,
  data: mediaSchema,
  errors: { 409: 'NOT_FAILED' },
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
  rateLimit({ name: 'upload', limit: 300, windowSeconds: 3600 }),
  async (req, res) => {
    const { type, sizeBytes } = presignSchema.parse(req.body);
    respond(
      res,
      await MediaService.presign(currentAuth(res).user.id, type, sizeBytes),
      { status: 201 },
    );
  },
);
// The request body is streamed straight to storage, so a 100 MB video is never buffered.
router.put('/:id/upload', async (req, res) => {
  const { id } = idParams.parse(req.params);
  await MediaService.receive(id, String(req.query.token ?? ''), req);
  res.status(204).end();
});
router.post('/:id/complete', requireUser, async (req, res) => {
  const { id } = idParams.parse(req.params);
  const { coverMs } = completeSchema.parse(req.body ?? {});
  respond(res, await MediaService.complete(currentAuth(res).user.id, id, coverMs));
});
router.post('/:id/retry', requireUser, async (req, res) => {
  const { id } = idParams.parse(req.params);
  respond(res, await MediaService.retry(currentAuth(res).user.id, id));
});
router.get('/:id', requireUser, async (req, res) => {
  const { id } = idParams.parse(req.params);
  respond(res, await MediaService.get(currentAuth(res).user.id, id));
});

export const MediaRoutes = router;
