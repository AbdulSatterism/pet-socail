import type { RequestHandler, Response } from 'express';
import AppError from '../errors/AppError';
import { type Auth, SessionService } from '../modules/auth/session.service';

/** Requires a logged-in user. Read it with `currentAuth(res)`. */
const requireUser: RequestHandler = async (req, res, next) => {
  const [scheme, token] = (req.headers.authorization ?? '').split(' ');
  if (scheme !== 'Bearer' || !token) throw new AppError(401, 'Please log in');
  res.locals.auth = await SessionService.authenticate(token);
  next();
};

export const currentAuth = (res: Response) => res.locals.auth as Auth;
export default requireUser;
