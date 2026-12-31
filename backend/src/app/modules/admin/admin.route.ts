import express, { type CookieOptions } from 'express';
import { z } from 'zod';
import config from '@/config';
import { document, errorResponse, json, registry } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { AdminRole } from '@/util/db';
import adminAuth, { ADMIN_COOKIE } from '../../middlewares/adminAuth';
import rateLimit from '../../middlewares/rateLimit';
import { systemStatusSchema } from '../system/system.route';
import { SystemService } from '../system/system.service';
import { ADMIN_SESSION_HOURS, AdminAuthService } from './adminAuth.service';
import { AdminAnnouncementRoutes } from './adminAnnouncements.route';
import { AdminContentRoutes } from './adminContent.route';
import { AdminMediaRoutes } from './adminMedia.route';
import { AdminProfilesRoutes } from './adminProfiles.route';
import { AdminReportsRoutes } from './adminReports.route';
import { AdminUsersRoutes } from './adminUsers.route';

const loginSchema = z.object({
  email: z.string().trim().toLowerCase().pipe(z.email()),
  password: z.string().min(1).max(200),
});
const totpSchema = z.object({
  ticket: z.string().min(1).max(4000),
  code: z.string().regex(/^\d{6}$/, 'must have 6 digits'),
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

document({
  method: 'post',
  path: '/admin/auth/login',
  tag: 'Admin',
  summary:
    'Step one: password. TOTP_SETUP also returns the secret for the QR code',
  body: loginSchema,
  data: z.object({
    step: z.enum(['TOTP', 'TOTP_SETUP']),
    ticket: z.string(),
    setup: z.object({ secret: z.string(), url: z.string() }).nullable(),
  }),
  errors: { 401: 'Wrong email or password', 429: 'Too many attempts' },
});
document({
  method: 'post',
  path: '/admin/auth/totp',
  tag: 'Admin',
  summary: 'Step two: authenticator code. Sets the session cookie',
  body: totpSchema,
  data: adminSchema,
  errors: { 401: 'CODE_INVALID or STEP_EXPIRED', 429: 'Too many attempts' },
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
  responses: {
    200: json(z.object({ data: adminSchema })),
    401: errorResponse('Not logged in'),
  },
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
  async (req, res) =>
    respond(res, await AdminAuthService.login(loginSchema.parse(req.body))),
);
router.post('/auth/totp', async (req, res) => {
  const { admin, token } = await AdminAuthService.confirmTotp(
    totpSchema.parse(req.body),
    req.ip,
  );
  res.cookie(ADMIN_COOKIE, token, {
    ...cookie,
    maxAge: ADMIN_SESSION_HOURS * 3600 * 1000,
  });
  respond(res, admin);
});
router.post('/auth/logout', (_req, res) => {
  res.clearCookie(ADMIN_COOKIE, cookie).status(204).end();
});
router.get('/auth/me', adminAuth(), (_req, res) =>
  respond(res, res.locals.admin),
);
router.get('/system', adminAuth(), async (_req, res) =>
  respond(res, await SystemService.status()),
);

router.use('/users', AdminUsersRoutes);
router.use('/profiles', AdminProfilesRoutes);
router.use('/reports', AdminReportsRoutes);
router.use('/content', AdminContentRoutes);
router.use('/media', AdminMediaRoutes);
router.use('/announcements', AdminAnnouncementRoutes);

export const AdminRoutes = router;
