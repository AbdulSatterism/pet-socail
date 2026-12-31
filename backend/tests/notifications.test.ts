import { randomUUID } from 'node:crypto';
import { afterAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { deliverAnnouncement, deliverNotification } from '@/app/modules/notifications/deliver';
import { mentionsIn, type NotifyJob } from '@/app/modules/notifications/notify';
import { deliverPush, Fcm, type PushJob } from '@/app/modules/notifications/push';
import { seedPlaces } from '@/DB';
import { closeQueues, notificationQueue, pushQueue } from '@/queues';
import { markOffline, markOnline } from '@/realtime/presence';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { adminCookie, api, cleanData, makeOwner, type Owner } from './helpers';

let jobs: (NotifyJob | { announcementId: string })[] = [];
let pushes: PushJob[] = [];
/** Those that wait, because the phone seems to be connected. */
let later: PushJob[] = [];
vi.spyOn(notificationQueue, 'add').mockImplementation((async (_: string, job: NotifyJob) => jobs.push(job)) as never);
vi.spyOn(pushQueue, 'add').mockImplementation((async (_: string, job: PushJob, opts?: { delay?: number }) =>
  (opts?.delay ? later : pushes).push(job)) as never);

let ana: Owner;
let ben: Owner;
let eve: Owner;

beforeEach(async () => {
  await cleanData();
  jobs = [];
  pushes = [];
  later = [];
  [ana, ben, eve] = [await makeOwner('Ana', 2), await makeOwner('Ben'), await makeOwner('Eve')];
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

/** What the worker does. */
const work = async () => {
  for (const job of jobs.splice(0)) await deliverNotification(job as NotifyJob);
};
const inbox = async (who: Owner) =>
  (await api('get', '/notifications', who.accessToken).expect(200)).body.data;
const publish = async (who: Owner, caption = 'Hello') => {
  const id = randomUUID();
  await who.call('post', '/posts').send({ id, caption }).expect(201);
  return id;
};
const say = (who: Owner, postId: string, body: string, parentId?: string) => {
  const id = randomUUID();
  return who.call('post', `/posts/${postId}/comments`).send({ id, body, parentId }).expect(201).then(() => id);
};

describe('notifications', () => {
  it('group paws of one post, count people once, and start again after reading', async () => {
    const id = await publish(ana);
    await ben.call('put', `/posts/${id}/paw`);
    await eve.call('put', `/posts/${id}/paw`);
    await ben.call('delete', `/posts/${id}/paw`);
    await ben.call('put', `/posts/${id}/paw`);
    await ana.call('put', `/posts/${id}/paw`); // the own one is not news
    await work();
    const rows = await inbox(ana);
    expect(rows).toHaveLength(1);
    expect(rows[0]).toMatchObject({
      type: 'POST_REACTION', actor: { name: 'Eve 1' }, othersCount: 1, entityId: id, profileId: ana.pets[0], read: false,
    });
    expect(pushes.map(p => p.body)).toEqual(["Ben 1 gave Ana 1's post a paw", "Eve 1 and 1 other gave Ana 1's post a paw"]);

    await api('post', '/notifications/read', ana.accessToken).send({ id: rows[0].id }).expect(204);
    const max = await makeOwner('Max');
    await max.call('put', `/posts/${id}/paw`);
    await work();
    expect((await inbox(ana)).map((n: { othersCount: number }) => n.othersCount)).toEqual([0, 1]);
  });

  it('tell about follows, requests, friends, comments, replies and mentions', async () => {
    await ben.call('put', `/profiles/${ana.pets[0]}/follow`);
    await eve.call('put', `/profiles/${ana.pets[0]}/friend`);
    await ana.call('post', `/requests/friends/${eve.pets[0]}/accept`);
    const id = await publish(ana, 'With @ben_1 and @nobody and mail@ben_1');
    const comment = await say(ben, id, 'Nice');
    await say(ana, id, 'Thanks', comment);
    await say(eve, id, 'Look @ben_1', comment);
    await work();
    const types = async (who: Owner) => (await inbox(who)).map((n: { type: string }) => n.type).sort();
    expect(await types(ana)).toEqual(['COMMENT', 'FOLLOW', 'FRIEND_REQUEST']);
    // Eve's reply mentions Ben, who is told about it once.
    expect(await types(ben)).toEqual(['COMMENT_REPLY', 'MENTION']);
    expect(await types(eve)).toEqual(['FRIEND_ACCEPTED']);
    expect(mentionsIn('@a @Ben_1 x@y.com')).toEqual(['ben_1']);
  });

  it('take a cancelled friend request back, and ask a private profile', async () => {
    await api('patch', `/me/profiles/${ana.pets[0]}`, ana.accessToken).send({ isPrivate: true });
    await ben.call('put', `/profiles/${ana.pets[0]}/follow`);
    await ben.call('put', `/profiles/${ana.pets[0]}/friend`);
    await work();
    expect(await inbox(ana)).toHaveLength(2);
    await ben.call('delete', `/profiles/${ana.pets[0]}/friend`);
    expect(await inbox(ana)).toMatchObject([{ type: 'FOLLOW', entityType: 'FOLLOW_REQUEST' }]);
  });

  it('never come from blocked or muted profiles', async () => {
    const id = await publish(ana);
    await ben.call('put', `/posts/${id}/paw`);
    await work();
    await say(ben, id, 'Late');
    await ana.call('post', `/profiles/${ben.pets[0]}/block`).expect(204);
    await work();
    expect(await inbox(ana)).toEqual([]);
    expect((await api('get', '/counters', ana.accessToken)).body.data.notifications).toBe(0);
    await ana.call('put', `/profiles/${eve.pets[0]}/mute`);
    await eve.call('put', `/posts/${id}/paw`);
    await work();
    expect(await inbox(ana)).toEqual([]);
  });

  it('mark read up to a moment, only the own ones', async () => {
    const id = await publish(ana);
    await ben.call('put', `/posts/${id}/paw`);
    await work();
    const [row] = await inbox(ana);
    await api('post', '/notifications/read', ben.accessToken).send({ id: row.id }).expect(204);
    await api('post', '/notifications/read', ana.accessToken).send({ before: new Date(0).toISOString() }).expect(204);
    expect((await inbox(ana))[0].read).toBe(false);
    await api('post', '/notifications/read', ana.accessToken).send({ before: row.createdAt }).expect(204);
    expect((await inbox(ana))[0].read).toBe(true);
    await api('post', '/notifications/read', ana.accessToken).send({}).expect(400);
  });
});

describe('push', () => {
  const token = 'phone-token-1234567890';
  const register = (who: Owner, value = token) =>
    api('put', '/me/devices', who.accessToken).send({ token: value, platform: 'ANDROID' }).expect(204);
  const job = (who: Owner): PushJob => ({ userId: who.userId, category: 'COMMENTS', title: 't', body: 'b', data: {} });

  it('is only logged without Firebase', async () => {
    await register(ana);
    const spy = vi.spyOn(Fcm, 'send');
    await deliverPush(job(ana));
    expect(spy).not.toHaveBeenCalled();
    spy.mockRestore();
  });

  it('goes to every phone, forgets dead ones, and respects the settings', async () => {
    await register(ana);
    await register(ana, 'dead-token-1234567890');
    Fcm.isReady = true;
    const spy = vi.spyOn(Fcm, 'send').mockImplementation(async t => (t.startsWith('dead') ? 'dead' : 'sent'));
    try {
      await deliverPush(job(ana));
      expect(spy).toHaveBeenCalledTimes(2);
      expect((await prisma.deviceToken.findMany()).map(d => d.token)).toEqual([token]);

      const off = await api('patch', '/me/push-settings', ana.accessToken).send({ COMMENTS: false }).expect(200);
      expect(off.body.data).toMatchObject({ COMMENTS: false, MESSAGES: true });
      await deliverPush(job(ana));
      expect(spy).toHaveBeenCalledTimes(2);

      await register(ben); // the phone changed hands
      await deliverPush({ ...job(ana), category: null });
      expect(spy).toHaveBeenCalledTimes(2);
      await api('post', '/me/devices/remove', ben.accessToken).send({ token }).expect(204);
      expect(await prisma.deviceToken.count()).toBe(0);

      await register(ana);
      spy.mockRejectedValue(new Error('down'));
      await expect(deliverPush({ ...job(ana), category: null })).rejects.toThrow('down'); // tried again
    } finally {
      spy.mockRestore();
      Fcm.isReady = false;
    }
  });

  it('is not sent to somebody who has the app open', async () => {
    const id = await publish(ana);
    await markOnline(ana.userId);
    await ben.call('put', `/posts/${id}/paw`);
    await work();
    expect(pushes).toEqual([]);
    expect(await inbox(ana)).toHaveLength(1);

    // The job looks again: still open means no push, a lost phone gets it after all.
    await register(ana);
    Fcm.isReady = true;
    const spy = vi.spyOn(Fcm, 'send').mockResolvedValue('sent');
    try {
      expect(later).toHaveLength(1);
      await deliverPush(later[0]!);
      expect(spy).not.toHaveBeenCalled();
      await markOffline(ana.userId);
      await deliverPush(later[0]!);
      expect(spy).toHaveBeenCalledTimes(1);
      // A message that was read meanwhile needs none.
      const chat = { entityType: 'CHAT', entityId: ben.pets[0]!, profileId: ana.pets[0]! };
      await deliverPush({ ...later[0]!, data: chat });
      expect(spy).toHaveBeenCalledTimes(1);
    } finally {
      spy.mockRestore();
      Fcm.isReady = false;
    }
  });
});

describe('announcements', () => {
  it('reach a segment once, and are recorded', async () => {
    await seedPlaces();
    const { id: cityId } = await prisma.city.findUniqueOrThrow({ where: { name: 'Dhaka' } });
    await prisma.user.updateMany({ where: { id: { in: [ana.userId, ben.userId] } }, data: { cityId } });
    await prisma.profile.updateMany({ where: { ownerId: ben.userId }, data: { species: 'DOG' } });
    const as = async (role: 'MODERATOR' | 'SUPPORT') => adminCookie(role);
    const body = { title: 'Vaccine day', body: 'Free for cats on Friday', cityId, species: 'CAT' };
    await api('post', '/admin/announcements').set('Cookie', await as('SUPPORT')).send(body).expect(403);
    const count = await api('get', `/admin/announcements/audience?cityId=${cityId}&species=CAT`).set('Cookie', await as('MODERATOR'));
    expect(count.body.data.owners).toBe(1);
    await api('post', '/admin/announcements').set('Cookie', await as('MODERATOR')).send(body).expect(201);

    const { announcementId } = jobs[0] as { announcementId: string };
    await deliverAnnouncement(announcementId);
    await deliverAnnouncement(announcementId);
    expect(await inbox(ana)).toMatchObject([{ type: 'ANNOUNCEMENT', title: 'Vaccine day', actor: null }]);
    expect(await inbox(ben)).toEqual([]);
    expect(pushes).toHaveLength(1);
    const list = await api('get', '/admin/announcements').set('Cookie', await as('MODERATOR'));
    expect(list.body.data[0]).toMatchObject({ recipients: 1, city: 'Dhaka', sentAt: expect.any(String) });
    expect(await prisma.adminAuditLog.count({ where: { action: 'ANNOUNCEMENT_SEND' } })).toBeGreaterThan(0);
  });
});
