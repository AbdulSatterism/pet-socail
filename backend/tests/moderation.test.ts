import argon2 from 'argon2';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { repairCounters } from '@/app/modules/social/counters';
import { closeQueues } from '@/queues';
import { cleanup } from '@/queues/cleanup';
import { type AdminRole, prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { storage } from '@/util/storage';
import { adminCookie, api, cleanData, makeOwner, type Owner, outbox } from './helpers';

let ana: Owner;
let ben: Owner;

beforeEach(async () => {
  await cleanData();
  await prisma.adminAuditLog.deleteMany();
  ana = await makeOwner('Ana');
  ben = await makeOwner('Ben', 2);
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

const report = (who: Owner, reason: string, target = ben.pets[0]) =>
  who.call('post', '/reports').send({ target: 'PROFILE', targetId: target, reason });
const admin = async (method: 'get' | 'post', path: string, role: AdminRole = 'MODERATOR') =>
  api(method, `/admin${path}`).set('Cookie', await adminCookie(role));
const queue = async (query = '') => (await admin('get', `/reports${query}`)).body.data;
const resolve = async (id: string, body: object, role?: AdminRole) => {
  const cookie = await adminCookie(role ?? 'MODERATOR');
  return api('post', `/admin/reports/${id}/resolve`).set('Cookie', cookie).send(body);
};

describe('reports', () => {
  it('shows the worst first, once per person', async () => {
    const eve = await makeOwner('Eve');
    await report(ana, 'SPAM').expect(204);
    await report(ana, 'SPAM').expect(204);
    await report(eve, 'ANIMAL_CRUELTY').expect(204);
    await report(ana, 'NOPE').expect(400);
    await report(ana, 'SPAM', ana.pets[0]).expect(400);

    const open = await queue();
    expect(open.map((r: { reason: string }) => r.reason)).toEqual(['ANIMAL_CRUELTY', 'SPAM']);
    expect(open[0]).toMatchObject({ severity: 1, preview: { name: 'Ben 1', owner: { id: ben.userId } } });
    expect(await queue('?reason=SPAM')).toHaveLength(1);
    // The reported owner never learns who it was.
    expect(JSON.stringify((await api('get', '/me', ben.accessToken)).body)).not.toContain('report');
  });

  it('closes all reports about one profile with one decision, and can open again', async () => {
    const eve = await makeOwner('Eve');
    await report(ana, 'SPAM');
    await report(eve, 'SCAM');
    const [first] = await queue();
    const done = await resolve(first.id, { decision: 'DISMISS', reason: 'Nothing wrong' });
    expect(done.status).toBe(200);
    expect(done.body.data).toMatchObject({ status: 'DISMISSED', otherReports: 1, resolvedBy: 'MODERATOR' });
    expect(await queue()).toEqual([]);
    expect(await queue('?status=DISMISSED')).toHaveLength(2);
    expect((await resolve(first.id, { decision: 'DISMISS', reason: 'Again' })).status).toBe(409);
    expect(await prisma.adminAuditLog.count({ where: { action: 'REPORT_RESOLVE' } })).toBe(1);

    await report(ana, 'HARASSMENT').expect(204);
    expect(await queue()).toMatchObject([{ reason: 'HARASSMENT', status: 'OPEN' }]);
  });

  it('can hide the profile: nobody sees it and it cannot act', async () => {
    await report(ana, 'SPAM');
    const [{ id }] = await queue();
    expect((await resolve(id, { decision: 'HIDE', reason: 'Spam' })).body.data.preview.hidden).toBe(true);
    await ana.call('get', `/profiles/${ben.pets[0]}`).expect(404);
    await ben.call('get', `/profiles/${ben.pets[0]}`).expect(200);
    const act = await ben.call('put', `/profiles/${ana.pets[0]}/follow`).expect(403);
    expect(act.body.error.code).toBe('PROFILE_HIDDEN');
    await ben.as(1)('put', `/profiles/${ana.pets[0]}/follow`).expect(200);
    expect((await admin('get', '/profiles?state=HIDDEN')).body.data).toHaveLength(1);
  });

  it('can warn, suspend and ban the owner', async () => {
    const decide = async (decision: string) => {
      await report(ana, 'SCAM');
      const [{ id }] = await queue();
      return resolve(id, { decision, reason: 'Asked for money' });
    };
    expect((await decide('WARN')).status).toBe(200);
    expect(outbox.at(-1)).toEqual({ template: 'warning', to: ben.email, message: 'Asked for money' });
    await api('get', '/me', ben.accessToken).expect(200);

    expect((await decide('BAN')).status).toBe(200);
    const closed = await api('get', '/me', ben.accessToken).expect(403);
    expect(closed.body.error.code).toBe('ACCOUNT_BANNED');
    await ana.call('get', `/profiles/${ben.pets[1]}`).expect(404);
  });

  it('is for the right roles', async () => {
    await report(ana, 'SPAM');
    const [{ id }] = await queue();
    expect((await admin('get', '/reports', 'SUPPORT')).status).toBe(200);
    expect((await admin('get', '/reports', 'FINANCE')).status).toBe(403);
    expect((await resolve(id, { decision: 'DISMISS', reason: 'No' + 'pe' }, 'SUPPORT')).status).toBe(403);
    expect((await resolve(id, { decision: 'DISMISS' })).status).toBe(400);
  });
});

describe('account deletion', () => {
  const request = (password?: string) =>
    api('post', '/me/deletion', ben.accessToken).send({ password });

  it('needs the password, hides the account and can be taken back', async () => {
    await prisma.user.update({
      where: { id: ben.userId },
      data: { passwordHash: await argon2.hash('Good-Pass-1') },
    });
    expect((await request('wrong').expect(400)).body.error.code).toBe('PASSWORD_WRONG');
    await request('Good-Pass-1').expect(204);
    expect(outbox.at(-1)?.template).toBe('deletion-requested');
    await api('get', '/me', ben.accessToken).expect(401);
    await ana.call('get', `/profiles/${ben.pets[0]}`).expect(404);

    const login = await api('post', '/auth/login')
      .send({ email: ben.email, password: 'Good-Pass-1' })
      .expect(200);
    const token = login.body.data.accessToken;
    const me = await api('get', '/me', token).expect(200);
    const days = (Date.parse(me.body.data.deleteAfter) - Date.now()) / 86_400_000;
    expect(days).toBeCloseTo(14, 1);
    const blocked = await api('get', `/profiles/${ana.pets[0]}`, token)
      .set('X-Profile-Id', ben.pets[0]!)
      .expect(403);
    expect(blocked.body.error.code).toBe('ACCOUNT_PENDING_DELETION');

    expect((await api('delete', '/me/deletion', token).expect(200)).body.data.deleteAfter).toBeNull();
    await ana.call('get', `/profiles/${ben.pets[0]}`).expect(200);
    await cleanup(Date.now() + 15 * 86_400_000);
    expect((await prisma.user.findUniqueOrThrow({ where: { id: ben.userId } })).status).toBe('ACTIVE');
  });

  it('removes personal data and files after the wait, and frees the email', async () => {
    await ana.call('put', `/profiles/${ben.pets[0]}/friend`);
    await ben.call('post', `/requests/friends/${ana.pets[0]}/accept`).expect(200);
    await storage.put('public', 'img/ben/1080.webp', Buffer.from('x'));
    await prisma.media.create({
      data: { uploaderId: ben.userId, type: 'IMAGE', status: 'READY', key: 'img/ben/1080.webp' },
    });
    await request().expect(204); // a Google account has no password
    await cleanup(Date.now() + 13 * 86_400_000);
    expect(await prisma.profile.count({ where: { ownerId: ben.userId } })).toBe(2);

    await cleanup(Date.now() + 14.1 * 86_400_000);
    const user = await prisma.user.findUniqueOrThrow({ where: { id: ben.userId } });
    expect(user).toMatchObject({ status: 'DELETED', fullName: null, passwordHash: null, cityId: null });
    expect(user.email).not.toContain('ben');
    expect(await prisma.profile.count({ where: { ownerId: ben.userId } })).toBe(0);
    expect(await prisma.session.count({ where: { userId: ben.userId } })).toBe(0);
    await expect(storage.get('public', 'img/ben/1080.webp')).rejects.toThrow();
    const friend = await prisma.profile.findUniqueOrThrow({ where: { id: ana.pets[0] } });
    expect(friend).toMatchObject({ friendCount: 0, followerCount: 0 });
    expect(await repairCounters()).toBe(0);
    await prisma.user.create({ data: { email: ben.email } });
  });
});
