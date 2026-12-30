import argon2 from 'argon2';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { emailQueue } from '@/queues';
import { safeEqual, sha256 } from '@/util/crypto';
import { prisma } from '@/util/db';
import AppError from '../../errors/AppError';
import { GoogleLogin } from './google';
import { OtpService } from './otp.service';
import { type Client, SessionService } from './session.service';

const hash = (password: string) =>
  argon2.hash(password, { type: argon2.argon2id });

// Checked when there is no account, so both failures take the same time.
const dummyHash = hash('no-such-user');

type Purpose = 'signup' | 'reset';
/** Short proof that a code was entered. `purpose` stops use as any other token. */
const proof = (purpose: Purpose, claims: object) =>
  jwtHelper.createToken(
    { purpose, ...claims },
    config.jwt.access_secret,
    '30m',
  );

const readProof = (purpose: Purpose, token: string) => {
  try {
    const claims = jwtHelper.verifyToken(token, config.jwt.access_secret);
    if (claims.purpose === purpose) return claims;
  } catch {
    // handled below
  }
  throw new AppError(
    400,
    'This step took too long. Please start again.',
    'STEP_EXPIRED',
  );
};

/** Changes with the password, so a reset token works only once. */
const passwordMark = (passwordHash: string | null) =>
  sha256(passwordHash ?? 'none');

const startSignup = async (email: string, ip: string) => {
  const exists = await prisma.user.count({ where: { email } });
  return OtpService.issue(email, 'VERIFY_EMAIL', ip, code =>
    exists
      ? { template: 'already-registered', to: email }
      : { template: 'signup-code', to: email, code },
  );
};

const verifySignup = async (email: string, code: string) => {
  await OtpService.verify(email, 'VERIFY_EMAIL', code);
  return { signupToken: proof('signup', { email }) };
};

const completeSignup = async (
  input: { signupToken: string; password: string },
  client: Client,
) => {
  const { email } = readProof('signup', input.signupToken) as { email: string };
  if (await prisma.user.count({ where: { email } })) {
    throw new AppError(409, 'This email already has an account', 'EMAIL_TAKEN');
  }
  const now = new Date();
  const user = await prisma.user.create({
    data: {
      email,
      passwordHash: await hash(input.password),
      emailVerifiedAt: now,
      ageConfirmedAt: now,
      termsAcceptedAt: now,
    },
  });
  return SessionService.create(user.id, client);
};

const login = async (
  input: { email: string; password: string },
  client: Client,
) => {
  const user = await prisma.user.findUnique({ where: { email: input.email } });
  const ok = await argon2.verify(
    user?.passwordHash ?? (await dummyHash),
    input.password,
  );
  if (!user?.passwordHash || !ok || user.status === 'DELETED') {
    throw new AppError(
      401,
      'Email or password is wrong',
      'INVALID_CREDENTIALS',
    );
  }
  await SessionService.ensureUsable(user);
  return SessionService.create(user.id, client);
};

const forgotPassword = async (email: string, ip: string) => {
  const user = await prisma.user.findUnique({ where: { email } });
  return OtpService.issue(email, 'RESET_PASSWORD', ip, code =>
    user && user.status !== 'DELETED'
      ? { template: 'reset-code', to: email, code }
      : null,
  );
};

const verifyReset = async (email: string, code: string) => {
  await OtpService.verify(email, 'RESET_PASSWORD', code);
  const user = await prisma.user.findUniqueOrThrow({ where: { email } });
  return {
    resetToken: proof('reset', {
      sub: user.id,
      mark: passwordMark(user.passwordHash),
    }),
  };
};

const resetPassword = async (input: {
  resetToken: string;
  password: string;
}) => {
  const claims = readProof('reset', input.resetToken);
  const user = await prisma.user.findUnique({ where: { id: claims.sub } });
  if (
    !user ||
    !safeEqual(String(claims.mark), passwordMark(user.passwordHash))
  ) {
    throw new AppError(
      400,
      'This step was already used. Please start again.',
      'STEP_EXPIRED',
    );
  }
  await prisma.user.update({
    where: { id: user.id },
    data: { passwordHash: await hash(input.password) },
  });
  await SessionService.revokeAll(user.id);
  await emailQueue.add('password-changed', {
    template: 'password-changed',
    to: user.email,
  });
};

const googleLogin = async (idToken: string, client: Client) => {
  const google = await GoogleLogin.verify(idToken);
  let user = await prisma.user.findUnique({
    where: { googleId: google.googleId },
  });

  if (!user) {
    // An unverified address may belong to someone else.
    if (!google.emailVerified) {
      throw new AppError(
        403,
        'Verify this email with Google first',
        'GOOGLE_EMAIL_UNVERIFIED',
      );
    }
    const now = new Date();
    user = await prisma.user.upsert({
      where: { email: google.email },
      update: { googleId: google.googleId },
      // The app shows the age and terms text beside the Google button.
      create: {
        email: google.email,
        googleId: google.googleId,
        fullName: google.name?.slice(0, 80),
        emailVerifiedAt: now,
        ageConfirmedAt: now,
        termsAcceptedAt: now,
      },
    });
  }
  await SessionService.ensureUsable(user);
  return SessionService.create(user.id, client);
};

export const AuthService = {
  completeSignup,
  forgotPassword,
  googleLogin,
  login,
  resetPassword,
  startSignup,
  verifyReset,
  verifySignup,
};
