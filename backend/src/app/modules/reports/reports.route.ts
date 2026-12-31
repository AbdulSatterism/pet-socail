import express from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { ReportReason } from '@/util/db';
import actAs, { currentActor } from '../../middlewares/actAs';
import requireUser, { currentAuth } from '../../middlewares/auth';
import rateLimit from '../../middlewares/rateLimit';
import { ReportsService } from './reports.service';

const schema = z.object({
  // The other targets are added with the features that make them.
  target: z.enum(['PROFILE', 'POST', 'COMMENT', 'STORY', 'MESSAGE']),
  targetId: z.uuid(),
  reason: z.enum(ReportReason),
  details: z
    .string()
    .trim()
    .max(1000)
    .transform(v => v || undefined)
    .optional(),
});
document({
  method: 'post',
  path: '/reports',
  tag: 'Reports',
  summary: 'Tell the moderators about something',
  auth: 'user',
  actor: true,
  body: schema,
  errors: { 404: 'Not found', 429: 'RATE_LIMITED' },
});

const router = express.Router();
router.post(
  '/',
  requireUser,
  actAs,
  rateLimit({
    name: 'report',
    limit: 30,
    windowSeconds: 24 * 3600,
    key: (_req, res) => currentAuth(res).user.id,
  }),
  async (req, res) => {
    await ReportsService.create(currentActor(res), schema.parse(req.body));
    res.status(204).end();
  },
);

export const ReportRoutes = router;
