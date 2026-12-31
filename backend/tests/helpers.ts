import request from 'supertest';
import { vi } from 'vitest';
import app from '@/app';
import { SessionService } from '@/app/modules/auth/session.service';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { emailQueue } from '@/queues';
import type { EmailJob } from '@/shared/emailTemplate';
import { type AdminRole, prisma } from '@/util/db';
import { redis } from '@/util/redis';

type Method = 'get' | 'post' | 'patch' | 'delete' | 'put';

export const api = (method: Method, path: string, token?: string) => {
  const call = request(app)[method](`/api/v1${path}`);
  return token ? call.set('Authorization', `Bearer ${token}`) : call;
};

/** Emails are caught here in place of the queue. */
export const outbox: EmailJob[] = [];
vi.spyOn(emailQueue, 'add').mockImplementation((async (_name: string, job: EmailJob) => {
  outbox.push(job);
}) as never);

export const lastCode = () => {
  const job = outbox.at(-1);
  if (!job || !('code' in job)) throw new Error('No code was sent');
  return job.code;
};

export const cleanData = async () => {
  outbox.length = 0;
  await redis.flushdb();
  await prisma.moderationAction.deleteMany();
  await prisma.report.deleteMany();
  await prisma.announcement.deleteMany();
  await prisma.media.deleteMany();
  await prisma.otpCode.deleteMany();
  await prisma.user.deleteMany();
};

/** An owner with pets, made directly for tests that are not about sign-up. */
export const makeOwner = async (name: string, pets = 1, cityId?: number) => {
  const user = await prisma.user.create({
    data: { email: `${name.toLowerCase()}@example.test`, fullName: `${name} Owner`, cityId },
  });
  const { accessToken } = await SessionService.create(user.id, {});
  const ids: string[] = [];
  for (let i = 1; i <= pets; i++) {
    const res = await api('post', '/me/pets', accessToken)
      .send({ name: `${name} ${i}`, species: 'CAT' })
      .expect(201);
    ids.push(res.body.data.id);
  }
  /** Calls the API as one of the pets. */
  const as = (pet = 0) => (method: Method, path: string) =>
    api(method, path, accessToken).set('X-Profile-Id', ids[pet]!);
  return { userId: user.id, email: user.email, accessToken, pets: ids, as, call: as(0) };
};
export type Owner = Awaited<ReturnType<typeof makeOwner>>;

export const adminCookie = async (role: AdminRole) => {
  const admin = await prisma.adminUser.upsert({
    where: { email: `${role}@example.test` },
    create: { email: `${role}@example.test`, name: role, role, passwordHash: 'x' },
    update: {},
  });
  return `bs_admin=${jwtHelper.createToken({ sub: admin.id }, config.jwt.admin_secret, '1h')}`;
};

export const PASSWORD = 'Good-Pass-1';

/** Goes through the real sign-up calls. */
export const signUp = async (email: string) => {
  await api('post', '/auth/signup/start').send({ email }).expect(202);
  const verified = await api('post', '/auth/signup/verify')
    .send({ email, code: lastCode() })
    .expect(200);
  const done = await api('post', '/auth/signup/complete')
    .send({
      signupToken: verified.body.data.signupToken,
      password: PASSWORD,
      ageConfirmed: true,
      termsAccepted: true,
    })
    .expect(201);
  return done.body.data as { accessToken: string; refreshToken: string };
};
