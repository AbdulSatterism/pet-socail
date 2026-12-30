import request from 'supertest';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import app from '@/app';
import { seedAdmins } from '@/DB';
import { closeQueues } from '@/queues';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';

const credentials = { email: 'admin@example.test', password: 'Correct-Horse-1' };
const login = (body: object = credentials) =>
  request(app).post('/api/v1/admin/auth/login').send(body);

beforeEach(async () => {
  await redis.flushdb();
  await prisma.adminAuditLog.deleteMany();
  await prisma.adminUser.deleteMany();
  await seedAdmins({ ...credentials, allRoles: false });
});

afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

describe('admin login', () => {
  it('sets a protected cookie, writes the audit log and never returns the hash', async () => {
    const res = await login({ ...credentials, email: ' Admin@Example.test ' });

    expect(res.status).toBe(200);
    expect(res.body.data).toEqual({
      id: expect.any(String),
      email: credentials.email,
      name: 'Super Admin',
      role: 'SUPER_ADMIN',
    });
    const cookie = res.headers['set-cookie']?.[0] ?? '';
    expect(cookie).toContain('HttpOnly');
    expect(cookie).toContain('SameSite=Strict');
    expect(await prisma.adminAuditLog.count({ where: { action: 'ADMIN_LOGIN' } })).toBe(1);
  });

  it('answers the same for a wrong password and an unknown email', async () => {
    const wrong = await login({ ...credentials, password: 'nope' });
    const unknown = await login({ ...credentials, email: 'nobody@example.test' });

    expect(wrong.status).toBe(401);
    expect(wrong.body.error.code).toBe('INVALID_CREDENTIALS');
    expect(unknown.status).toBe(401);
    expect(unknown.body).toEqual(wrong.body);
  });

  it('blocks the 11th attempt from one address', async () => {
    for (let i = 0; i < 10; i++) expect((await login({ email: 'x' })).status).toBe(400);

    const res = await login();
    expect(res.status).toBe(429);
    expect(res.body.error.code).toBe('RATE_LIMITED');
    expect(Number(res.headers['retry-after'])).toBeGreaterThan(0);
  });
});

describe('admin session', () => {
  it('opens protected routes until logout', async () => {
    const agent = request.agent(app);
    await agent.post('/api/v1/admin/auth/login').send(credentials).expect(200);

    const me = await agent.get('/api/v1/admin/auth/me').expect(200);
    expect(me.body.data.email).toBe(credentials.email);
    await agent.get('/api/v1/admin/system').expect(200);

    await agent.post('/api/v1/admin/auth/logout').expect(204);
    await agent.get('/api/v1/admin/auth/me').expect(401);
  });

  it('rejects a missing or forged cookie', async () => {
    await request(app).get('/api/v1/admin/system').expect(401);
    await request(app).get('/api/v1/admin/system').set('Cookie', 'bs_admin=abc').expect(401);
  });

  it('stops at once when the account is deactivated', async () => {
    const agent = request.agent(app);
    await agent.post('/api/v1/admin/auth/login').send(credentials).expect(200);
    await prisma.adminUser.updateMany({ data: { isActive: false } });
    await agent.get('/api/v1/admin/auth/me').expect(401);
  });
});
