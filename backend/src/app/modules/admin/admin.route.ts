import express, { type CookieOptions } from 'express';
import { z } from 'zod';
import config from '@/config';
import { errorResponse, json, registry } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { AdminRole } from '@/util/db';
import adminAuth, { ADMIN_COOKIE } from '../../middlewares/adminAuth';
import rateLimit from '../../middlewares/rateLimit';
import { systemStatusSchema } from '../system/system.route';
import { SystemService } from '../system/system.service';
import { ADMIN_SESSION_HOURS, AdminAuthService } from './adminAuth.service';

const loginSchema = z.object({
  email: z.string().trim().toLowerCase().pipe(z.email()),
  password: z.string().min(1).max(200),
});
const adminSchema = registry.register(
  'Admin',
  z.object({
    id: z.uuid(),
    email: z.email(),
    name: z.string(),
    role: z.enum(AdminRole),
  }),
);
const security = [{ adminCookie: [] }];
const tags = ['Admin'];

registry.registerPath({
  method: 'post',
  path: '/api/v1/admin/auth/login',
  tags,
  request: { body: { required: true, content: { 'application/json': { schema: loginSchema } } } },
  responses: {
    200: json(z.object({ data: adminSchema }), 'Sets the session cookie'),
    400: errorResponse('Invalid input'),
    401: errorResponse('Wrong email or password'),
    429: errorResponse('Too many attempts'),
  },
});
registry.registerPath({
  method: 'post',
  path: '/api/v1/admin/auth/logout',
  tags,
  responses: { 204: { description: 'Session cookie removed' } },
});
registry.registerPath({
  method: 'get',
  path: '/api/v1/admin/auth/me',
  tags,
  security,
  responses: { 200: json(z.object({ data: adminSchema })), 401: errorResponse('Not logged in') },
});
registry.registerPath({
  method: 'get',
  path: '/api/v1/admin/system',
  tags,
  security,
  responses: {
    200: json(z.object({ data: systemStatusSchema })),
    401: errorResponse('Not logged in'),
  },
});

const cookie: CookieOptions = {
  httpOnly: true,
  secure: config.is_production,
  // Strict also stops other sites from sending requests as the admin.
  sameSite: 'strict',
  path: '/api/v1/admin',
};

const router = express.Router();

router.post(
  '/auth/login',
  rateLimit({ name: 'admin-login', limit: 10, windowSeconds: 15 * 60 }),
  async (req, res) => {
    const { admin, token } = await AdminAuthService.login(loginSchema.parse(req.body), req.ip);
    res.cookie(ADMIN_COOKIE, token, { ...cookie, maxAge: ADMIN_SESSION_HOURS * 3600 * 1000 });
    respond(res, admin);
  },
);
router.post('/auth/logout', (_req, res) => {
  res.clearCookie(ADMIN_COOKIE, cookie).status(204).end();
});
router.get('/auth/me', adminAuth(), (_req, res) => respond(res, res.locals.admin));
router.get('/system', adminAuth(), async (_req, res) =>
  respond(res, await SystemService.status()),
);

export const AdminRoutes = router;
