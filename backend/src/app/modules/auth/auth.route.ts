import express, { type Request } from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { getSetting } from '@/util/settings';
import rateLimit from '../../middlewares/rateLimit';
import { AuthService } from './auth.service';
import { type Client, SessionService } from './session.service';

const email = z.string().trim().toLowerCase().max(254).pipe(z.email());
const code = z.string().regex(/^\d{6}$/, 'must have 6 digits');
const password = z.string().min(8, 'must have at least 8 characters').max(128);
const token = z.string().min(1).max(4000);
const yes = z.literal(true);

const schemas = {
  email: z.object({ email }),
  code: z.object({ email, code }),
  complete: z.object({
    signupToken: token,
    password,
    ageConfirmed: yes,
    termsAccepted: yes,
  }),
  login: z.object({ email, password: z.string().min(1).max(128) }),
  reset: z.object({ resetToken: token, password }),
  refresh: z.object({ refreshToken: token }),
  google: z.object({ idToken: token, ageConfirmed: yes, termsAccepted: yes }),
};
const tokens = z.object({ accessToken: z.string(), refreshToken: z.string() });
const sent = z.object({ resendAfterSeconds: z.number().int() });

const doc = (
  path: string,
  summary: string,
  body: z.ZodType,
  data?: z.ZodType,
  extra: { status?: number; errors?: Record<number, string> } = {},
) =>
  document({
    method: 'post',
    path: `/auth${path}`,
    tag: 'Auth',
    summary,
    body,
    data,
    ...extra,
  });

const limited = {
  status: 202,
  errors: { 429: 'RESEND_TOO_SOON or RATE_LIMITED' },
};
const badCode = { errors: { 400: 'CODE_INVALID or CODE_EXPIRED' } };
doc(
  '/signup/start',
  'Send a sign-up code. Same answer when the email is taken',
  schemas.email,
  sent,
  limited,
);
doc(
  '/signup/verify',
  'Exchange the code for a sign-up token',
  schemas.code,
  z.object({ signupToken: z.string() }),
  badCode,
);
doc('/signup/complete', 'Create the account', schemas.complete, tokens, {
  status: 201,
  errors: { 400: 'Invalid input or STEP_EXPIRED', 409: 'EMAIL_TAKEN' },
});
doc('/login', 'Log in with email and password', schemas.login, tokens, {
  errors: {
    401: 'INVALID_CREDENTIALS',
    403: 'ACCOUNT_SUSPENDED or ACCOUNT_BANNED',
    429: 'RATE_LIMITED',
  },
});
doc(
  '/google',
  'Log in or sign up with a Google ID token',
  schemas.google,
  tokens,
  {
    errors: {
      401: 'GOOGLE_TOKEN_INVALID',
      403: 'GOOGLE_EMAIL_UNVERIFIED',
      503: 'GOOGLE_LOGIN_OFF',
    },
  },
);
doc(
  '/refresh',
  'New tokens. The old refresh token stops working',
  schemas.refresh,
  tokens,
  {
    errors: { 401: 'Log in again', 403: 'ACCOUNT_SUSPENDED or ACCOUNT_BANNED' },
  },
);
doc('/logout', 'End this login', schemas.refresh);
doc(
  '/password/forgot',
  'Send a reset code. Same answer when there is no account',
  schemas.email,
  sent,
  limited,
);
doc(
  '/password/verify',
  'Exchange the code for a reset token',
  schemas.code,
  z.object({ resetToken: z.string() }),
  badCode,
);
doc(
  '/password/reset',
  'Set a new password and log out everywhere',
  schemas.reset,
);

const ipOf = (req: Request) => req.ip ?? 'unknown';
const clientOf = (req: Request): Client => ({
  ip: req.ip,
  userAgent: req.get('user-agent'),
});

const router = express.Router();
const loginLimit = rateLimit({
  name: 'login',
  limit: () => getSetting('login.maxPer15MinPerIp'),
  windowSeconds: 15 * 60,
});
// Codes have their own try limit; this one slows down guessing across many emails.
const codeLimit = rateLimit({
  name: 'code',
  limit: 60,
  windowSeconds: 15 * 60,
});

router.post('/signup/start', async (req, res) => {
  const body = schemas.email.parse(req.body);
  respond(res, await AuthService.startSignup(body.email, ipOf(req)), {
    status: 202,
  });
});
router.post('/signup/verify', codeLimit, async (req, res) => {
  const body = schemas.code.parse(req.body);
  respond(res, await AuthService.verifySignup(body.email, body.code));
});
router.post('/signup/complete', async (req, res) => {
  const body = schemas.complete.parse(req.body);
  respond(res, await AuthService.completeSignup(body, clientOf(req)), {
    status: 201,
  });
});
router.post('/login', loginLimit, async (req, res) => {
  respond(
    res,
    await AuthService.login(schemas.login.parse(req.body), clientOf(req)),
  );
});
router.post('/google', loginLimit, async (req, res) => {
  const body = schemas.google.parse(req.body);
  respond(res, await AuthService.googleLogin(body.idToken, clientOf(req)));
});
router.post('/refresh', async (req, res) => {
  const body = schemas.refresh.parse(req.body);
  respond(res, await SessionService.refresh(body.refreshToken, clientOf(req)));
});
router.post('/logout', async (req, res) => {
  await SessionService.revokeByToken(
    schemas.refresh.parse(req.body).refreshToken,
  );
  res.status(204).end();
});
router.post('/password/forgot', async (req, res) => {
  const body = schemas.email.parse(req.body);
  respond(res, await AuthService.forgotPassword(body.email, ipOf(req)), {
    status: 202,
  });
});
router.post('/password/verify', codeLimit, async (req, res) => {
  const body = schemas.code.parse(req.body);
  respond(res, await AuthService.verifyReset(body.email, body.code));
});
router.post('/password/reset', async (req, res) => {
  await AuthService.resetPassword(schemas.reset.parse(req.body));
  res.status(204).end();
});

export const AuthRoutes = router;
