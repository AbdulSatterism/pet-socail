import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { io as connect, type Socket } from 'socket.io-client';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import app from '@/app';
import { envSchema } from '@/config/env';
import { SessionService } from '@/app/modules/auth/session.service';
import { jwtHelper } from '@/helpers/jwtHelper';
import { socketHelper } from '@/helpers/socketHelper';
import { closeQueues } from '@/queues';
import { startWorkers } from '@/queues/workers';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';

const server = createServer(app);
const sockets = socketHelper.start(server);
const clients: Socket[] = [];
let url = '';
let stopWorkers: () => Promise<void>;

const open = (token?: string) => {
  const socket = connect(url, {
    transports: ['websocket'],
    reconnection: false,
    auth: token ? { token } : {},
  });
  clients.push(socket);
  return new Promise<Socket>((resolve, reject) => {
    socket.once('connect', () => resolve(socket));
    socket.once('connect_error', reject);
  });
};

beforeAll(async () => {
  await redis.flushdb();
  await new Promise<void>(done => server.listen(0, '127.0.0.1', done));
  url = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  stopWorkers = await startWorkers();
});

afterAll(async () => {
  clients.forEach(c => c.disconnect());
  await stopWorkers();
  await sockets.close();
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

describe('health', () => {
  it('reports every part as up', async () => {
    expect((await request(app).get('/health').expect(200)).body).toEqual({
      data: { status: 'ok' },
    });
    expect((await request(app).get('/ready').expect(200)).body).toEqual({
      data: { database: 'up', redis: 'up', worker: 'up' },
    });
  });
});

describe('job and socket', () => {
  it('sends a job through BullMQ and the answer to a connected client', async () => {
    const socket = await open();
    const pong = new Promise<{ requestId: string }>(done => socket.once('system:pong', done));

    const res = await request(app).post('/api/v1/dev/ping').expect(202);
    expect((await pong).requestId).toBe(res.body.data.requestId);
  });

  it('accepts a live session, refuses a forged token and drops a suspended user', async () => {
    await prisma.user.deleteMany();
    const user = await prisma.user.create({ data: { email: 'socket@example.test' } });
    const { accessToken } = await SessionService.create(user.id, {});
    const forged = jwtHelper.createToken({ sub: user.id }, 'some-other-secret', '1m');

    const socket = await open(accessToken);
    expect(socket.connected).toBe(true);
    await expect(open(forged)).rejects.toThrow('UNAUTHENTICATED');

    const dropped = new Promise(done => socket.once('disconnect', done));
    await SessionService.revokeAll(user.id);
    await dropped;
    await expect(open(accessToken)).rejects.toThrow('UNAUTHENTICATED');
  });
});

describe('errors', () => {
  it('uses one shape and shows no stack', async () => {
    const missing = await request(app).get('/api/v1/nope').expect(404);
    expect(missing.body).toEqual({
      error: { code: 'ROUTE_NOT_FOUND', message: expect.any(String) },
    });

    const broken = await request(app)
      .post('/api/v1/admin/auth/login')
      .set('Content-Type', 'application/json')
      .send('{"email":')
      .expect(400);
    expect(broken.body.error.code).toBe('BAD_REQUEST');
    expect(JSON.stringify(broken.body)).not.toContain('at ');
  });

  it('allows only known browser origins', async () => {
    const ok = await request(app).get('/health').set('Origin', 'http://localhost:3000');
    const bad = await request(app).get('/health').set('Origin', 'http://evil.test');
    expect(ok.headers['access-control-allow-origin']).toBe('http://localhost:3000');
    expect(bad.headers['access-control-allow-origin']).toBeUndefined();
  });
});

describe('config', () => {
  it('refuses sample secrets in production', () => {
    const result = envSchema.safeParse({
      ...process.env,
      NODE_ENV: 'production',
      PUBLIC_URL: 'https://api.example.test',
      JWT_ADMIN_SECRET: 'change-me-admin-session-secret-0123456789',
    });
    expect(result.error?.issues.map(i => i.path[0])).toEqual(['JWT_ADMIN_SECRET']);
  });
});

describe('data model', () => {
  it('refuses media with two parents', async () => {
    await expect(
      prisma.$executeRaw`INSERT INTO "Media" (id, "uploaderId", type, key, "postId", "storyId")
        VALUES (gen_random_uuid(), gen_random_uuid(), 'IMAGE', 'x', gen_random_uuid(), gen_random_uuid())`,
    ).rejects.toThrow(/Media_single_parent_check/);
  });
});
