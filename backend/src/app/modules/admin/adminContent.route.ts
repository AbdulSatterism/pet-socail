import express from 'express';
import { z } from 'zod';
import { document, pageMeta } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import {
  ContentStatus,
  ReportReason,
  ReportStatus,
  UserStatus,
  Visibility,
} from '@/util/db';
import adminAuth, { currentAdmin } from '../../middlewares/adminAuth';
import { AdminContentService } from './adminContent.service';

const type = z.enum(['POST', 'REEL', 'COMMENT', 'STORY']);
const listQuery = z.object({
  type: type.default('POST'),
  status: z.enum(['ACTIVE', 'HIDDEN', 'DELETED']).default('ACTIVE'),
  q: z.string().trim().max(100).optional(),
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
});
const params = z.object({ type, id: z.uuid() });
const reasonSchema = z.object({ reason: z.string().trim().min(3).max(500) });

export const previewSchema = z.object({
  profileId: z.uuid(),
  name: z.string(),
  handle: z.string(),
  avatarUrl: z.string().nullable(),
  text: z.string().nullable(),
  pictures: z.array(
    z.object({
      type: z.enum(['IMAGE', 'VIDEO']),
      url: z.string(),
      thumbUrl: z.string(),
    }),
  ),
  hidden: z.boolean(),
  owner: z.object({
    id: z.uuid(),
    email: z.string(),
    fullName: z.string().nullable(),
    status: z.enum(UserStatus),
  }),
});
const row = z.object({
  id: z.uuid(),
  type,
  status: z.enum(ContentStatus),
  createdAt: z.string(),
  preview: previewSchema,
});
const detail = row.extend({
  postId: z.uuid().nullable(),
  expiresAt: z.string().nullable(),
  visibility: z.enum(Visibility).nullable(),
  pawCount: z.number().int().nullable(),
  commentCount: z.number().int().nullable(),
  reports: z.array(
    z.object({
      id: z.uuid(),
      reason: z.enum(ReportReason),
      details: z.string().nullable(),
      status: z.enum(ReportStatus),
      createdAt: z.string(),
    }),
  ),
  history: z.array(
    z.object({
      id: z.uuid(),
      action: z.string(),
      reason: z.string(),
      createdAt: z.string(),
      adminName: z.string(),
    }),
  ),
});

const shared = { tag: 'Admin content', auth: 'admin' as const };
document({
  ...shared,
  method: 'get',
  path: '/admin/content',
  summary: 'Posts, comments or stories, newest first',
  query: listQuery,
  data: z.array(row),
  meta: pageMeta,
});
document({
  ...shared,
  method: 'get',
  path: '/admin/content/:type/:id',
  summary: 'One of them with its reports',
  params,
  data: detail,
  errors: { 404: 'Not found' },
});

const router = express.Router();
const canRead = adminAuth('MODERATOR', 'SUPPORT');
router.get('/', canRead, async (req, res) => {
  const { items, meta } = await AdminContentService.list(
    listQuery.parse(req.query),
  );
  respond(res, items, { meta });
});
router.get('/:type/:id', canRead, async (req, res) => {
  const target = params.parse(req.params);
  respond(res, await AdminContentService.get(target.type, target.id));
});
for (const [name, hide] of [
  ['hide', true],
  ['restore', false],
] as const) {
  document({
    ...shared,
    method: 'post',
    path: `/admin/content/:type/:id/${name}`,
    summary: hide ? 'Hide from every list' : 'Show again',
    params,
    body: reasonSchema,
    data: detail,
    errors: { 403: 'Role not allowed', 409: 'WRONG_STATUS' },
  });
  router.post(
    `/:type/:id/${name}`,
    adminAuth('MODERATOR'),
    async (req, res) => {
      const target = params.parse(req.params);
      const { reason } = reasonSchema.parse(req.body);
      respond(
        res,
        await AdminContentService.changeHidden(
          target.type,
          target.id,
          currentAdmin(req, res),
          hide,
          reason,
        ),
      );
    },
  );
}

export const AdminContentRoutes = router;
