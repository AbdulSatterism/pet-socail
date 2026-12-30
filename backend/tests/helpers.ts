import request from 'supertest';
import { vi } from 'vitest';
import app from '@/app';
import { emailQueue } from '@/queues';
import type { EmailJob } from '@/shared/emailTemplate';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';

export const api = (method: 'get' | 'post' | 'patch' | 'delete' | 'put', path: string, token?: string) => {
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
  await prisma.media.deleteMany();
  await prisma.otpCode.deleteMany();
  await prisma.user.deleteMany();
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
