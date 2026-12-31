import type { Request, RequestHandler, Response } from 'express';
import type { AdminRole } from '@/util/db';
import AppError from '../errors/AppError';
import { AdminAuthService, type PublicAdmin } from '../modules/admin/adminAuth.service';

export const ADMIN_COOKIE = 'bs_admin';

/** Requires an admin session. With roles, SUPER_ADMIN always passes too. */
const adminAuth =
  (...roles: AdminRole[]): RequestHandler =>
  async (req, res, next) => {
    const token: unknown = req.cookies?.[ADMIN_COOKIE];
    if (typeof token !== 'string' || !token) throw new AppError(401, 'Please log in');

    const admin = await AdminAuthService.fromToken(token);
    if (roles.length && admin.role !== 'SUPER_ADMIN' && !roles.includes(admin.role)) {
      throw new AppError(403, 'Your role cannot do this');
    }
    res.locals.admin = admin;
    next();
  };

/** For the audit log. */
export const currentAdmin = (req: Request, res: Response) => ({
  id: (res.locals.admin as PublicAdmin).id,
  ip: req.ip,
});

export default adminAuth;
