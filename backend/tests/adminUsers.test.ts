import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import config from '@/config';
import { jwtHelper } from '@/helpers/jwtHelper';
import { closeQueues } from '@/queues';
import { AdminRole, prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { api, cleanData, PASSWORD, signUp } from './helpers';

const email = 'nadia@example.test';
const cookies = {} as Record<AdminRole, string>;
let userId = '';
let tokens: { accessToken: string; refreshToken: string };

beforeEach(async () => {
  await cleanData();
  await prisma.adminAuditLog.deleteMany();
  await prisma.adminUser.deleteMany();
  for (const role of Object.values(AdminRole)) {
    const { id } = await prisma.adminUser.create({
      data: { email: `${role}@example.test`, name: role, role, passwordHash: 'x' },
    });
    cookies[role] = `bs_admin=${jwtHelper.createToken({ sub: id }, config.jwt.admin_secret, '1h')}`;
  }
  tokens = await signUp(email);
  userId = (await prisma.user.findFirstOrThrow()).id;
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

const as = (role: AdminRole, method: 'get' | 'post', path = '') =>
  api(method, `/admin/users${path}`).set('Cookie', cookies[role]);
const suspend = (body: object = { reason: 'Spam posts' }, role: AdminRole = 'MODERATOR') =>
  as(role, 'post', `/${userId}/suspend`).send(body);
const login = () => api('post', '/auth/login').send({ email, password: PASSWORD });

describe('users list', () => {
  it('shows a new user and searches by email, pet and status', async () => {
    await api('post', '/me/pets', tokens.accessToken).send({ name: 'Tuntuni', species: 'BIRD' });
    await signUp('other@example.test');

    const all = await as('SUPPORT', 'get').expect(200);
    expect(all.body.meta).toEqual({ page: 1, pageSize: 20, total: 2 });
    expect(all.body.data[0].email).toBe('other@example.test');
    expect(JSON.stringify(all.body)).not.toContain('argon2');

    const found = await as('SUPPORT', 'get', '?q=TUNTU');
    expect(found.body.data).toHaveLength(1);
    expect(found.body.data[0]).toMatchObject({ email, petCount: 1 });
    expect((await as('SUPPORT', 'get', '?status=SUSPENDED')).body.data).toEqual([]);
    const second = await as('SUPPORT', 'get', '?page=2&pageSize=1');
    expect(second.body.data[0].email).toBe(email);
  });

  it('is closed for app users and visitors', async () => {
    await api('get', '/admin/users').expect(401);
    await api('get', '/admin/users', tokens.accessToken).expect(401);
  });
});

describe('suspension', () => {
  it('logs the user out at once, blocks login and refresh, and is recorded', async () => {
    const res = await suspend().expect(200);
    expect(res.body.data).toMatchObject({ status: 'SUSPENDED', sessions: [] });
    expect(res.body.data.sanctions[0]).toMatchObject({ action: 'SUSPEND', reason: 'Spam posts' });

    for (const call of [
      api('get', '/me', tokens.accessToken),
      api('post', '/auth/refresh').send({ refreshToken: tokens.refreshToken }),
      login(),
    ]) {
      expect((await call.expect(403)).body.error.code).toBe('ACCOUNT_SUSPENDED');
    }
    // Only the right password reveals the suspension.
    await api('post', '/auth/login').send({ email, password: 'Wrong-Pass-1' }).expect(401);
    const log = await prisma.adminAuditLog.findFirstOrThrow({ where: { action: 'USER_SUSPEND' } });
    expect(log).toMatchObject({ targetId: userId, before: { status: 'ACTIVE' } });
    await suspend().expect(409);
  });

  it('ends when an admin restores the account, but the old login stays closed', async () => {
    await suspend();
    await as('MODERATOR', 'post', `/${userId}/restore`).send({ reason: 'Mistake' }).expect(200);
    await api('get', '/me', tokens.accessToken).expect(401);
    await login().expect(200);
  });

  it('ends by itself after the given days', async () => {
    const res = await suspend({ reason: 'Spam posts', days: 3 }).expect(200);
    expect(res.body.data.suspendedUntil).not.toBeNull();
    await prisma.user.updateMany({ data: { suspendedUntil: new Date(Date.now() - 1000) } });
    await login().expect(200);
    expect((await prisma.user.findFirstOrThrow()).status).toBe('ACTIVE');
  });

  it('needs a reason and the right role', async () => {
    await suspend({}).expect(400);
    await suspend(undefined, 'SUPPORT').expect(403);
    await suspend(undefined, 'FINANCE').expect(403);
    await suspend(undefined, 'SUPER_ADMIN').expect(200);
  });
});
