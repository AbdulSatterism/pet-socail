import express from 'express';
import { z } from 'zod';
import { document, pageMeta } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import {
  PageCategory,
  ProfileKind,
  ReportReason,
  ReportStatus,
  Species,
} from '@/util/db';
import adminAuth, { currentAdmin } from '../../middlewares/adminAuth';
import { AdminProfilesService } from './adminProfiles.service';

const listQuery = z.object({
  q: z.string().trim().max(100).optional(),
  kind: z.enum(ProfileKind).optional(),
  species: z.enum(Species).optional(),
  state: z.enum(['VISIBLE', 'HIDDEN', 'VERIFIED', 'PREMIUM']).optional(),
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
});
const idParams = z.object({ id: z.uuid() });
const reasonSchema = z.object({ reason: z.string().trim().min(3).max(500) });

const row = z.object({
  id: z.uuid(),
  kind: z.enum(ProfileKind),
  handle: z.string(),
  name: z.string(),
  avatarUrl: z.string().nullable(),
  species: z.enum(Species).nullable(),
  pageCategory: z.enum(PageCategory).nullable(),
  verified: z.boolean(),
  premium: z.boolean(),
  hidden: z.boolean(),
  followerCount: z.number().int(),
  createdAt: z.string(),
  owner: z.object({
    id: z.uuid(),
    email: z.string(),
    fullName: z.string().nullable(),
  }),
});
const detail = row.extend({
  bio: z.string().nullable(),
  breed: z.string().nullable(),
  traits: z.array(z.string()),
  isPrivate: z.boolean(),
  followingCount: z.number().int(),
  friendCount: z.number().int(),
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

const shared = { tag: 'Admin profiles', auth: 'admin' as const };
document({
  ...shared,
  method: 'get',
  path: '/admin/profiles',
  summary: 'Pets and pages',
  query: listQuery,
  data: z.array(row),
  meta: pageMeta,
});
document({
  ...shared,
  method: 'get',
  path: '/admin/profiles/:id',
  summary: 'One profile with its reports',
  params: idParams,
  data: detail,
  errors: { 404: 'Not found' },
});

const router = express.Router();
const canRead = adminAuth('MODERATOR', 'SUPPORT');

router.get('/', canRead, async (req, res) => {
  const { profiles, meta } = await AdminProfilesService.list(
    listQuery.parse(req.query),
  );
  respond(res, profiles, { meta });
});
router.get('/:id', canRead, async (req, res) => {
  respond(res, await AdminProfilesService.get(idParams.parse(req.params).id));
});
for (const [name, hide] of [
  ['hide', true],
  ['restore', false],
] as const) {
  document({
    ...shared,
    method: 'post',
    path: `/admin/profiles/:id/${name}`,
    summary: hide ? 'Hide from everyone but the owner' : 'Show again',
    params: idParams,
    body: reasonSchema,
    data: detail,
    errors: { 403: 'Role not allowed', 409: 'WRONG_STATUS' },
  });
  router.post(`/:id/${name}`, adminAuth('MODERATOR'), async (req, res) => {
    const { id } = idParams.parse(req.params);
    const { reason } = reasonSchema.parse(req.body);
    respond(
      res,
      await AdminProfilesService.changeHidden(
        id,
        currentAdmin(req, res),
        hide,
        reason,
      ),
    );
  });
}

export const AdminProfilesRoutes = router;
