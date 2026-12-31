import express from 'express';
import { z } from 'zod';
import { document, pageMeta } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { Species, UserStatus } from '@/util/db';
import adminAuth, { currentAdmin } from '../../middlewares/adminAuth';
import { AdminUsersService } from './adminUsers.service';

const listQuery = z.object({
  q: z.string().trim().max(100).optional(),
  status: z.enum(UserStatus).optional(),
  page: z.coerce.number().int().min(1).max(100_000).default(1),
  pageSize: z.coerce.number().int().min(1).max(100).default(20),
});
const idParams = z.object({ id: z.uuid() });
const reason = z.string().trim().min(3).max(500);
const suspendSchema = z.object({
  reason,
  days: z.number().int().min(1).max(365).optional(),
});
const reasonSchema = z.object({ reason });

const row = z.object({
  id: z.uuid(),
  email: z.string(),
  fullName: z.string().nullable(),
  avatarUrl: z.string().nullable(),
  city: z.string().nullable(),
  area: z.string().nullable(),
  status: z.enum(UserStatus),
  suspendedUntil: z.string().nullable(),
  createdAt: z.string(),
});
const detail = row.extend({
  bio: z.string().nullable(),
  emailVerified: z.boolean(),
  loginMethods: z.array(z.enum(['PASSWORD', 'GOOGLE'])),
  pets: z.array(
    z.object({
      id: z.uuid(),
      name: z.string(),
      handle: z.string(),
      avatarUrl: z.string().nullable(),
      species: z.enum(Species).nullable(),
      breed: z.string().nullable(),
      isPrimary: z.boolean(),
    }),
  ),
  sessions: z.array(
    z.object({
      id: z.uuid(),
      userAgent: z.string().nullable(),
      ip: z.string().nullable(),
      lastUsedAt: z.string(),
    }),
  ),
  sanctions: z.array(
    z.object({
      id: z.uuid(),
      action: z.string(),
      reason: z.string(),
      until: z.string().nullable(),
      createdAt: z.string(),
      adminName: z.string(),
    }),
  ),
});

const shared = { tag: 'Admin users', auth: 'admin' as const };
const wrong = {
  403: 'Role not allowed',
  404: 'User not found',
  409: 'WRONG_STATUS',
};
document({
  ...shared,
  method: 'get',
  path: '/admin/users',
  summary: 'Search users',
  query: listQuery,
  data: z.array(row.extend({ petCount: z.number().int() })),
  meta: pageMeta,
});
document({
  ...shared,
  method: 'get',
  path: '/admin/users/:id',
  summary: 'One user with pets, phones and history',
  params: idParams,
  data: detail,
  errors: { 404: 'User not found' },
});
const router = express.Router();
const canRead = adminAuth('MODERATOR', 'SUPPORT', 'FINANCE');
const canModerate = adminAuth('MODERATOR');

router.get('/', canRead, async (req, res) => {
  const { users, meta } = await AdminUsersService.list(
    listQuery.parse(req.query),
  );
  respond(res, users, { meta });
});
router.get('/:id', canRead, async (req, res) => {
  respond(res, await AdminUsersService.get(idParams.parse(req.params).id));
});
const actions = {
  warn: ['WARN', 'Send a warning by email', reasonSchema],
  suspend: ['SUSPEND', 'Suspend and log out everywhere', suspendSchema],
  ban: ['BAN', 'Close the account until it is restored', reasonSchema],
  restore: ['RESTORE', 'End a suspension or a ban', reasonSchema],
} as const;
for (const [name, [action, summary, body]] of Object.entries(actions)) {
  const path = `/:id/${name}`;
  document({
    ...shared,
    method: 'post',
    path: `/admin/users${path}`,
    summary,
    params: idParams,
    body,
    data: detail,
    errors: wrong,
  });
  router.post(path, canModerate, async (req, res) => {
    const { id } = idParams.parse(req.params);
    const input = body.parse(req.body);
    respond(
      res,
      await AdminUsersService.sanction(
        id,
        currentAdmin(req, res),
        action,
        input,
      ),
    );
  });
}

export const AdminUsersRoutes = router;
