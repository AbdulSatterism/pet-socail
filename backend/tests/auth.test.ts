import { generateKeyPairSync } from 'node:crypto';
import { OAuth2Client } from 'google-auth-library';
import jwt from 'jsonwebtoken';
import { afterAll, afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import config from '@/config';
import { GoogleLogin } from '@/app/modules/auth/google';
import { closeQueues } from '@/queues';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { currentStep, totpCode } from '@/util/totp';
import { api, cleanData, lastCode, outbox, PASSWORD, signUp } from './helpers';

const email = 'nadia@example.test';
const start = (to = email) => api('post', '/auth/signup/start').send({ email: to });
const verify = (code: string, to = email) =>
  api('post', '/auth/signup/verify').send({ email: to, code });
const login = (password = PASSWORD) => api('post', '/auth/login').send({ email, password });
const refresh = (refreshToken: string) => api('post', '/auth/refresh').send({ refreshToken });
const wrongOf = (code: string) => (code === '111111' ? '222222' : '111111');
/** Skips the 60 seconds between two codes. */
const skipWait = async () => {
  for (const key of await redis.keys('otp:wait:*')) await redis.del(key);
};

beforeEach(cleanData);
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

describe('sign-up code', () => {
  it('creates an account, and stores neither the code nor the password as text', async () => {
    await start(' Nadia@Example.test ').expect(202);
    const code = lastCode();
    expect(code).toMatch(/^\d{6}$/);
    expect(JSON.stringify(await prisma.otpCode.findMany())).not.toContain(code);

    await skipWait();
    const tokens = await signUp(email);
    const me = await api('get', '/me', tokens.accessToken).expect(200);
    expect(me.body.data).toMatchObject({ email, nextStep: 'OWNER_PROFILE', profiles: [] });
    expect(JSON.stringify(me.body)).not.toContain('passwordHash');
    const user = await prisma.user.findFirstOrThrow();
    expect(user.passwordHash).toMatch(/^\$argon2id\$/);
    expect(user.ageConfirmedAt).not.toBeNull();
  });

  it('refuses a wrong code and stops after 5 tries, even for the right code', async () => {
    await start();
    const code = lastCode();
    for (let left = 4; left >= 0; left--) {
      const res = await verify(wrongOf(code)).expect(400);
      expect(res.body.error).toMatchObject({
        code: 'CODE_INVALID',
        details: { attemptsLeft: left },
      });
    }
    expect((await verify(code).expect(400)).body.error.code).toBe('CODE_EXPIRED');
  });

  it('counts parallel guesses', async () => {
    await start();
    const wrong = wrongOf(lastCode());
    const codes = (await Promise.all(Array.from({ length: 12 }, () => verify(wrong)))).map(
      r => r.body.error.code,
    );
    expect(codes.filter(c => c === 'CODE_INVALID')).toHaveLength(5);
  });

  it('refuses an expired code and a used code', async () => {
    await start();
    const code = lastCode();
    await verify(code).expect(200);
    expect((await verify(code).expect(400)).body.error.code).toBe('CODE_EXPIRED');

    await skipWait();
    await start();
    await prisma.otpCode.updateMany({ data: { expiresAt: new Date(Date.now() - 1000) } });
    expect((await verify(lastCode()).expect(400)).body.error.code).toBe('CODE_EXPIRED');
  });

  it('lets a new code replace the old one', async () => {
    await start();
    const old = lastCode();
    await skipWait();
    await start();
    const latest = lastCode();
    if (old !== latest) await verify(old).expect(400);
    await verify(latest).expect(200);
  });

  it('makes the user wait 60 seconds and allows 5 codes an hour per email', async () => {
    await start().expect(202);
    const soon = await start().expect(429);
    expect(soon.body.error.code).toBe('RESEND_TOO_SOON');
    expect(Number(soon.headers['retry-after'])).toBeGreaterThan(50);

    for (let i = 0; i < 4; i++) {
      await skipWait();
      await start().expect(202);
    }
    await skipWait();
    expect((await start().expect(429)).body.error.code).toBe('RATE_LIMITED');
  });

  it('allows 5 codes an hour per address', async () => {
    for (let i = 0; i < 5; i++) await start(`user${i}@example.test`).expect(202);
    await start('user5@example.test').expect(429);
  });

  it('answers the same when the email is taken, and sends no code', async () => {
    const fresh = await start('new@example.test');
    await signUp(email);
    await skipWait();
    const taken = await start();
    expect(taken.status).toBe(fresh.status);
    expect(taken.body).toEqual(fresh.body);
    expect(outbox.at(-1)).toEqual({ template: 'already-registered', to: email });
    expect((await verify('123456')).body.error.code).toBe('CODE_INVALID');
  });

  it('needs a password of 8, the age and the terms', async () => {
    await start();
    const { signupToken } = (await verify(lastCode())).body.data;
    const send = (extra: object) =>
      api('post', '/auth/signup/complete').send({
        signupToken,
        password: PASSWORD,
        ageConfirmed: true,
        termsAccepted: true,
        ...extra,
      });
    await send({ password: 'short' }).expect(400);
    await send({ ageConfirmed: false }).expect(400);
    await send({ termsAccepted: false }).expect(400);
    expect((await send({ signupToken: 'abc' }).expect(400)).body.error.code).toBe('STEP_EXPIRED');
    await send({}).expect(201);
    expect((await send({}).expect(409)).body.error.code).toBe('EMAIL_TAKEN');
  });
});

describe('login and sessions', () => {
  it('answers the same for a wrong password and an unknown email', async () => {
    const unknown = await login().expect(401);
    await signUp(email);
    const wrong = await login('Wrong-Pass-1').expect(401);
    expect(wrong.body).toEqual(unknown.body);
    await login().expect(200);
  });

  it('changes the refresh token on each use; an old one ends the whole login', async () => {
    const first = await signUp(email);
    const other = (await login()).body.data;
    const second = (await refresh(first.refreshToken).expect(200)).body.data;
    expect(second.refreshToken).not.toBe(first.refreshToken);
    await api('get', '/me', second.accessToken).expect(200);

    await refresh(first.refreshToken).expect(401);
    await refresh(second.refreshToken).expect(401);
    await api('get', '/me', second.accessToken).expect(401);
    // Another phone is another login.
    await api('get', '/me', other.accessToken).expect(200);
  });

  it('gives at most one new login to two uses at the same moment', async () => {
    const { refreshToken } = await signUp(email);
    const both = await Promise.all([refresh(refreshToken), refresh(refreshToken)]);
    expect(both.map(r => r.status).sort()).toEqual([200, 401]);
    expect(await prisma.session.count({ where: { revokedAt: null } })).toBe(0);
  });

  it('refuses an expired refresh token', async () => {
    const { refreshToken } = await signUp(email);
    await prisma.session.updateMany({ data: { expiresAt: new Date(0) } });
    await refresh(refreshToken).expect(401);
  });

  it('logs out at once', async () => {
    const { accessToken, refreshToken } = await signUp(email);
    await api('post', '/auth/logout').send({ refreshToken }).expect(204);
    await api('get', '/me', accessToken).expect(401);
    await refresh(refreshToken).expect(401);
  });

  it('lists phones and logs one out, but never one of another user', async () => {
    const mine = await signUp(email);
    const phone = (await login()).body.data;
    const stranger = await signUp('other@example.test');
    const list = (await api('get', '/me/sessions', mine.accessToken).expect(200)).body.data;
    expect(list).toHaveLength(2);
    const id = list.find((s: { current: boolean }) => !s.current).id;

    await api('delete', `/me/sessions/${id}`, stranger.accessToken).expect(404);
    await api('delete', `/me/sessions/${id}`, mine.accessToken).expect(204);
    await api('get', '/me', phone.accessToken).expect(401);
    await api('get', '/me', mine.accessToken).expect(200);
  });

  it('refuses other token kinds and missing tokens', async () => {
    await start();
    const { signupToken } = (await verify(lastCode())).body.data;
    await api('get', '/me', signupToken).expect(401);
    await api('get', '/me').expect(401);
  });
});

describe('forgotten password', () => {
  const forgot = () => api('post', '/auth/password/forgot').send({ email });

  it('answers the same without an account, and sends nothing', async () => {
    const none = await forgot().expect(202);
    expect(outbox).toHaveLength(0);
    await signUp(email);
    await skipWait();
    expect((await forgot().expect(202)).body).toEqual(none.body);
    expect(outbox.at(-1)?.template).toBe('reset-code');
  });

  it('sets the password once, logs out everywhere and tells the owner', async () => {
    const old = await signUp(email);
    await forgot();
    const code = lastCode();
    expect((await verify(code)).status).toBe(400); // not a sign-up code
    const { resetToken } = (
      await api('post', '/auth/password/verify').send({ email, code }).expect(200)
    ).body.data;
    const reset = (password: string) =>
      api('post', '/auth/password/reset').send({ resetToken, password });

    await reset('New-Pass-22').expect(204);
    expect(outbox.at(-1)?.template).toBe('password-changed');
    await api('get', '/me', old.accessToken).expect(401);
    await login().expect(401);
    await login('New-Pass-22').expect(200);
    await reset('Third-Pass-3').expect(400);
  });
});

describe('Google login', () => {
  const google = (idToken = 'token') =>
    api('post', '/auth/google').send({ idToken, ageConfirmed: true, termsAccepted: true });
  const identity = { googleId: 'g-1', email, emailVerified: true, name: 'Nadia' };

  it('is off without a client id', async () => {
    expect((await google().expect(503)).body.error.code).toBe('GOOGLE_LOGIN_OFF');
  });

  it('creates an account, then finds it again', async () => {
    const spy = vi.spyOn(GoogleLogin, 'verify').mockResolvedValue(identity);
    await google().expect(200);
    await google().expect(200);
    spy.mockRestore();
    expect(await prisma.user.findMany({ select: { fullName: true } })).toEqual([
      { fullName: 'Nadia' },
    ]);
  });

  it('links an account only when Google verified the email', async () => {
    await signUp(email);
    const spy = vi.spyOn(GoogleLogin, 'verify');
    spy.mockResolvedValueOnce({ ...identity, emailVerified: false });
    await google().expect(403);
    expect((await prisma.user.findFirstOrThrow()).googleId).toBeNull();
    spy.mockResolvedValueOnce(identity);
    await google().expect(200);
    spy.mockRestore();
    expect((await prisma.user.findFirstOrThrow()).googleId).toBe('g-1');
    expect(await prisma.user.count()).toBe(1);
  });
});

describe('Google ID tokens', () => {
  const audience = 'our-web-client.apps.googleusercontent.com';
  const { privateKey, publicKey } = generateKeyPairSync('rsa', {
    modulusLength: 2048,
    publicKeyEncoding: { type: 'spki', format: 'pem' },
    privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
  });
  /** Signed like Google does it, with our key in the place of Google's. */
  const sign = (claims: object = {}, key = privateKey) =>
    jwt.sign(
      {
        iss: 'https://accounts.google.com',
        aud: audience,
        sub: 'g-1',
        email: 'Nadia@Example.test',
        email_verified: true,
        name: 'Nadia',
        iat: Math.floor(Date.now() / 1000) - 10,
        exp: Math.floor(Date.now() / 1000) + 600,
        ...claims,
      },
      key,
      { algorithm: 'RS256', keyid: 'k1' },
    );
  const google = (idToken: string) =>
    api('post', '/auth/google').send({ idToken, ageConfirmed: true, termsAccepted: true });

  beforeEach(() => {
    config.google_client_ids = [audience];
    vi.spyOn(OAuth2Client.prototype, 'getFederatedSignonCertsAsync').mockResolvedValue({
      certs: { k1: publicKey },
    } as never);
  });
  afterEach(() => {
    config.google_client_ids = [];
    vi.mocked(OAuth2Client.prototype.getFederatedSignonCertsAsync).mockRestore();
  });

  it('give our own login tokens to a new user, and to an account that has the email', async () => {
    const first = (await google(sign()).expect(200)).body.data;
    const me = (await api('get', '/me', first.accessToken).expect(200)).body.data;
    expect(me).toMatchObject({ email, fullName: 'Nadia', hasPassword: false, nextStep: 'OWNER_PROFILE' });
    await refresh(first.refreshToken).expect(200);

    await signUp('old@example.test');
    const before = await prisma.user.findUniqueOrThrow({ where: { email: 'old@example.test' } });
    const claims = { sub: 'g-2', email: 'old@example.test' };
    const linked = (await google(sign(claims)).expect(200)).body.data;
    expect((await api('get', '/me', linked.accessToken)).body.data.id).toBe(before.id);
    // The password still works.
    await api('post', '/auth/login').send({ email: 'old@example.test', password: PASSWORD }).expect(200);
    expect(await prisma.user.count()).toBe(2);
  });

  it('are refused for another audience, signer or issuer, when old, and when unverified', async () => {
    const other = generateKeyPairSync('rsa', {
      modulusLength: 2048,
      publicKeyEncoding: { type: 'spki', format: 'pem' },
      privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
    });
    const past = Math.floor(Date.now() / 1000) - 7200;
    for (const token of [
      sign({ aud: 'some-other-app.apps.googleusercontent.com' }),
      sign({ iss: 'https://evil.test' }),
      sign({ iat: past, exp: past + 60 }),
      sign({}, other.privateKey),
      'nonsense',
    ]) {
      expect((await google(token).expect(401)).body.error.code).toBe('GOOGLE_TOKEN_INVALID');
    }
    await google(sign({ email_verified: false })).expect(403);
    expect(await prisma.user.count()).toBe(0);
  });
});

describe('authenticator codes', () => {
  it('matches the RFC 6238 examples', () => {
    const secret = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
    expect(totpCode(secret, currentStep(59_000))).toBe('287082');
    expect(totpCode(secret, currentStep(1_111_111_109_000))).toBe('081804');
    expect(totpCode(secret, currentStep(20_000_000_000_000))).toBe('353130');
  });
});
