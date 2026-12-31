import { randomUUID } from 'node:crypto';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { io as connect, type Socket } from 'socket.io-client';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import app from '@/app';
import { SessionService } from '@/app/modules/auth/session.service';
import { socketHelper } from '@/helpers/socketHelper';
import { closeQueues, pushQueue } from '@/queues';
import { cleanup } from '@/queues/cleanup';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { storage } from '@/util/storage';
import { adminCookie, api, cleanData, makeOwner, type Owner } from './helpers';

const server = createServer(app);
const sockets = socketHelper.start(server);
let url = '';
let clients: Socket[] = [];
let ana: Owner;
let ben: Owner;
const pushes: { userId: string; title: string; body: string }[] = [];

type Message = { id: string; clientId: string; body: string; createdAt: string; conversationId: string };
type Reply = { ok: boolean; data: Message & { type: string; picture: object | null; card: { text: string } | null }; error: { code: string } };
type Phone = { socket: Socket; got: Message[]; events: [string, Record<string, unknown>][] };

const phone = (owner: Owner) =>
  new Promise<Phone>((resolve, reject) => {
    const socket = connect(url, {
      transports: ['websocket'],
      reconnection: false,
      forceNew: true,
      auth: { token: owner.accessToken },
    });
    clients.push(socket);
    const it: Phone = { socket, got: [], events: [] };
    socket.on('message:new', p => it.got.push(p.message));
    socket.onAny((name, payload) => it.events.push([name, payload]));
    socket.once('connect', () => resolve(it));
    socket.once('connect_error', reject);
  });
const send = (from: Phone, owner: Owner, to: string, extra: object = {}, pet = 0) =>
  from.socket.timeout(4000).emitWithAck('message:send', {
    profileId: owner.pets[pet],
    to,
    clientId: randomUUID(),
    type: 'TEXT',
    body: 'Hi',
    ...extra,
  }) as Promise<Reply>;
const until = (check: () => boolean | Promise<boolean>) =>
  vi.waitFor(async () => { if (!(await check())) throw new Error('not yet'); }, { timeout: 4000, interval: 20 });
const befriend = async () => {
  await ana.call('put', `/profiles/${ben.pets[0]}/friend`).expect(200);
  await ben.call('post', `/requests/friends/${ana.pets[0]}/accept`).expect(200);
};
const chats = async (who: Owner, kind = 'inbox', pet = 0) =>
  (await who.as(pet)('get', `/conversations?kind=${kind}`).expect(200)).body.data;
const counters = async (who: Owner) =>
  (await api('get', '/counters', who.accessToken).expect(200)).body.data.profiles[0];
const history = async (who: Owner, id: string, query = '') =>
  (await who.call('get', `/conversations/${id}/messages${query}`).expect(200)).body.data as Message[];

beforeAll(async () => {
  await new Promise<void>(done => server.listen(0, '127.0.0.1', done));
  url = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  vi.spyOn(pushQueue, 'add').mockImplementation((async (_: string, job: (typeof pushes)[number], opts?: { delay?: number }) => {
    // A delayed one looks again later, because the phone seems to be connected.
    if (!opts?.delay) pushes.push(job);
  }) as never);
});
beforeEach(async () => {
  await cleanData();
  await prisma.conversation.deleteMany();
  pushes.length = 0;
  ana = await makeOwner('Ana', 2);
  ben = await makeOwner('Ben', 2);
});
afterEach(async () => {
  clients.forEach(c => c.disconnect());
  clients = [];
  await until(() => sockets.io.sockets.sockets.size === 0);
});
afterAll(async () => {
  await sockets.close();
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

describe('two friends', () => {
  beforeEach(befriend);

  it('chat in real time, on every phone, in one order', async () => {
    const [a, a2, b] = await Promise.all([phone(ana), phone(ana), phone(ben)]);
    const burst = await Promise.all([
      ...[1, 2, 3, 4, 5].map(n => send(a, ana, ben.pets[0]!, { body: `a${n}` })),
      ...[1, 2, 3, 4, 5].map(n => send(b, ben, ana.pets[0]!, { body: `b${n}` })),
    ]);
    expect(burst.every(r => r.ok)).toBe(true);
    await until(() => [a, a2, b].every(p => p.got.length === 10));
    const order = (await history(ana, burst[0]!.data.conversationId)).map(m => m.id);
    expect(new Set(order).size).toBe(10);
    expect((await history(ben, burst[0]!.data.conversationId)).map(m => m.id)).toEqual(order);
    const times = (await prisma.message.findMany()).map(m => m.createdAt.getTime());
    expect(new Set(times).size).toBe(10);
    expect(pushes).toEqual([]); // both are online
  });

  it('save a message once, however often it is sent', async () => {
    const a = await phone(ana);
    const clientId = randomUUID();
    const all = await Promise.all([1, 2, 3].map(() => send(a, ana, ben.pets[0]!, { clientId })));
    expect(new Set(all.map(r => r.data.id)).size).toBe(1);
    expect(await prisma.message.count()).toBe(1);
    expect((await counters(ben)).chats).toBe(1);
  });

  it('catch up in order after being offline, and get a push meanwhile', async () => {
    const a = await phone(ana);
    const b = await phone(ben);
    const first = await send(a, ana, ben.pets[0]!, { body: 'one' });
    b.socket.disconnect();
    await until(async () => !(await redis.exists(`presence:${ben.userId}`)));
    for (const body of ['two', 'three', 'four']) await send(a, ana, ben.pets[0]!, { body });
    expect(pushes.map(p => p.body)).toEqual(['two', 'three', 'four']);
    expect(pushes[0]).toMatchObject({ userId: ben.userId, title: 'Ana 1', data: { entityType: 'CHAT', entityId: ana.pets[0] } });

    const { conversationId, createdAt } = first.data;
    const page = await ben.call('get', `/conversations/${conversationId}/messages?limit=2&after=${createdAt}`);
    expect(page.body.data.map((m: Message) => m.body)).toEqual(['two', 'three']);
    const rest = await history(ben, conversationId, `?after=${createdAt}&cursor=${page.body.meta.nextCursor}`);
    expect(rest.map(m => m.body)).toEqual(['four']);
  });

  it('get nothing on a phone after its logout', async () => {
    const [a, b] = await Promise.all([phone(ana), phone(ben)]);
    const { refreshToken } = await SessionService.create(ben.userId, {});
    await api('post', '/auth/logout').send({ refreshToken }).expect(204);
    await until(() => !b.socket.connected);
    await until(async () => !(await redis.exists(`presence:${ben.userId}`)));
    await send(a, ana, ben.pets[0]!, { body: 'later' });
    expect(b.got).toEqual([]);
    expect(pushes.map(p => p.body)).toEqual(['later']);
  });

  it('see typing, read marks and who is online', async () => {
    const a = await phone(ana);
    const { data } = await send(a, ana, ben.pets[0]!);
    const b = await phone(ben);
    await until(() => a.events.some(([n, p]) => n === 'presence' && p.online === true));
    expect((await chats(ana))[0]).toMatchObject({ online: true, otherReadAt: null });
    b.socket.emit('typing:start', { profileId: ben.pets[0], conversationId: data.conversationId });
    await until(() => a.events.some(([n, p]) => n === 'typing' && p.on === true && p.profileId === ana.pets[0]));

    const late = await send(a, ana, ben.pets[0]!, { body: 'late' });
    const read = (at: string) =>
      b.socket.emitWithAck('message:read', { profileId: ben.pets[0], conversationId: data.conversationId, at });
    await read(data.createdAt);
    expect((await chats(ben))[0].unreadCount).toBe(1); // the late one
    await read(late.data.createdAt);
    expect((await counters(ben)).chats).toBe(0);
    await until(() => a.events.filter(([n]) => n === 'message:read').length === 2);
    expect((await chats(ana))[0].otherReadAt).toBe(late.data.createdAt);
    b.socket.disconnect();
    await until(() => a.events.some(([n, p]) => n === 'presence' && p.online === false));
  });

  it('send pictures, posts and answers to stories', async () => {
    const [a, b] = await Promise.all([phone(ana), phone(ben)]);
    const picture = async (owner: Owner) => {
      const id = randomUUID();
      await storage.put('public', `img/${id}.webp`, Buffer.from('x'));
      await prisma.media.create({ data: { id, uploaderId: owner.userId, type: 'IMAGE', status: 'READY', key: `img/${id}.webp`, thumbKey: `img/${id}.webp`, width: 5, height: 5 } });
      return id;
    };
    const mediaId = await picture(ana);
    expect((await send(a, ana, ben.pets[0]!, { type: 'IMAGE', body: undefined, mediaId })).data.picture).not.toBeNull();
    expect((await send(a, ana, ben.pets[0]!, { type: 'IMAGE', body: undefined, mediaId })).error.code).toBe('MEDIA_NOT_READY');

    const eve = await makeOwner('Eve');
    const postId = randomUUID();
    await eve.call('post', '/posts').send({ id: postId, caption: 'Secret', visibility: 'FOLLOWERS' }).expect(201);
    expect((await send(a, ana, ben.pets[0]!, { type: 'POST', refId: postId })).ok).toBe(false);
    await ana.call('put', `/profiles/${eve.pets[0]}/follow`).expect(200);
    const shared = await send(a, ana, ben.pets[0]!, { type: 'POST', refId: postId, body: undefined });
    expect(shared.data.card?.text).toBe('Secret');
    await until(() => b.got.some(m => m.id === shared.data.id));
    // Ben does not follow Eve, so the card stays closed for him.
    expect((b.got.find(m => m.id === shared.data.id) as unknown as Reply['data']).card).toBeNull();

    const storyId = randomUUID();
    await ben.call('post', '/stories').send({ id: storyId, mediaId: await picture(ben), caption: 'Mine' }).expect(201);
    expect((await send(a, ana, ben.pets[0]!, { type: 'STORY_REPLY', refId: storyId, body: 'Cute' })).data.card?.text).toBe('Mine');
    expect((await send(a, ana, eve.pets[0]!, { type: 'STORY_REPLY', refId: storyId, body: 'x' })).ok).toBe(false);
  });

  it('delete for one side only', async () => {
    const a = await phone(ana);
    const one = await send(a, ana, ben.pets[0]!, { body: 'one' });
    const two = await send(a, ana, ben.pets[0]!, { body: 'two' });
    const id = one.data.conversationId;
    await ben.call('delete', `/messages/${two.data.id}`).expect(204);
    expect((await history(ben, id)).map(m => m.body)).toEqual(['one']);
    expect((await chats(ben))[0].lastMessage.body).toBe('one');
    await ben.call('delete', `/conversations/${id}`).expect(204);
    expect(await chats(ben)).toEqual([]);
    expect(await history(ana, id)).toHaveLength(2);
    await send(a, ana, ben.pets[0]!, { body: 'three' });
    expect((await history(ben, id)).map(m => m.body)).toEqual(['three']);
    await ben.as(1)('delete', `/messages/${one.data.id}`).expect(404);
  });

  it('a muted chat sends no push', async () => {
    const a = await phone(ana);
    const { data } = await send(a, ana, ben.pets[0]!);
    expect((await ben.call('put', `/conversations/${data.conversationId}/mute`).expect(200)).body.data.muted).toBe(true);
    await send(a, ana, ben.pets[0]!);
    expect(pushes).toHaveLength(1);
  });
});

describe('strangers', () => {
  it('land in requests until the other side accepts or answers', async () => {
    const [a, b] = await Promise.all([phone(ana), phone(ben)]);
    const { data } = await send(a, ana, ben.pets[0]!);
    expect(await chats(ben)).toEqual([]);
    expect((await chats(ben, 'requests'))[0]).toMatchObject({ id: data.conversationId, isRequest: true });
    expect((await chats(ana))[0]).toMatchObject({ isWaiting: true, online: false });
    expect(await counters(ben)).toMatchObject({ chats: 0, requests: 1 });
    // Reading a request is not told.
    await b.socket.emitWithAck('message:read', { profileId: ben.pets[0], conversationId: data.conversationId, at: data.createdAt });
    expect((await chats(ana))[0].otherReadAt).toBeNull();
    expect(a.events.some(([n]) => n === 'message:read')).toBe(false);

    for (let i = 0; i < 4; i++) expect((await send(a, ana, ben.pets[0]!)).ok).toBe(true);
    expect((await send(a, ana, ben.pets[0]!)).error.code).toBe('REQUEST_PENDING');
    await ana.call('post', `/conversations/${data.conversationId}/accept`).expect(200);
    expect((await chats(ana))[0].isWaiting).toBe(true); // cannot accept the own one

    expect((await send(b, ben, ana.pets[0]!)).ok).toBe(true);
    expect((await chats(ben))[0]).toMatchObject({ isRequest: false });
    expect((await send(a, ana, ben.pets[0]!)).ok).toBe(true);
  });

  it('are let in when they become friends', async () => {
    const a = await phone(ana);
    await send(a, ana, ben.pets[0]!);
    await befriend();
    expect(await chats(ben, 'requests')).toEqual([]);
    expect(await chats(ben)).toHaveLength(1);
  });

  it('may be refused by the settings of a profile', async () => {
    const a = await phone(ana);
    const policy = (messagePolicy: string) =>
      api('patch', `/me/profiles/${ben.pets[0]}`, ben.accessToken).send({ messagePolicy }).expect(200);
    await policy('FRIENDS');
    expect((await send(a, ana, ben.pets[0]!)).error.code).toBe('CANNOT_MESSAGE');
    expect((await ana.call('get', `/conversations/with/${ben.pets[0]}`)).body.data).toMatchObject({ canWrite: false, chat: null });
    await befriend();
    expect((await send(a, ana, ben.pets[0]!)).ok).toBe(true);
    await policy('NOBODY');
    expect((await send(a, ana, ben.pets[0]!)).error.code).toBe('CANNOT_MESSAGE');
  });

  it('can start only so many chats a day', async () => {
    await redis.set(`rl:message-new:${ana.userId}`, 20, 'EX', 100);
    const a = await phone(ana);
    expect((await send(a, ana, ben.pets[0]!)).error.code).toBe('RATE_LIMITED');
  });
});

describe('safety', () => {
  it('a blocked owner can neither write nor see the chat, with any pet', async () => {
    await befriend();
    const [a, b] = await Promise.all([phone(ana), phone(ben)]);
    const { data } = await send(a, ana, ben.pets[0]!);
    await until(() => b.got.length === 1);
    await ana.call('post', `/profiles/${ben.pets[0]}/block`).expect(204);
    for (const [from, owner, others] of [[b, ben, ana], [a, ana, ben]] as const) {
      for (const pet of [0, 1]) {
        for (const to of others.pets) expect((await send(from, owner, to, {}, pet)).error.code).toBe('CANNOT_MESSAGE');
      }
      expect(await chats(owner)).toEqual([]);
      await owner.call('get', `/conversations/${data.conversationId}/messages`).expect(404);
      expect((await counters(owner)).chats).toBe(0);
    }
    expect(await prisma.message.count()).toBe(1);
  });

  it('refuses a foreign profile, bad input and a chat of others', async () => {
    await befriend();
    const [a, eve] = await Promise.all([phone(ana), makeOwner('Eve')]);
    const { data } = await send(a, ana, ben.pets[0]!);
    expect((await send(a, ana, ben.pets[0]!, { profileId: ben.pets[1] })).error.code).toBe('PROFILE_NOT_OWNED');
    expect((await send(a, ana, ben.pets[0]!, { body: ' ' })).error.code).toBe('VALIDATION_ERROR');
    expect((await send(a, ana, ana.pets[1]!)).error.code).toBe('OWN_PROFILE');
    expect((await a.socket.emitWithAck('message:send', 'nonsense')).ok).toBe(false);
    await eve.call('get', `/conversations/${data.conversationId}`).expect(404);
    await eve.call('delete', `/messages/${data.id}`).expect(404);
    await ana.as(1)('get', `/conversations/${data.conversationId}`).expect(404);
  });

  it('lets a moderator remove a reported message, and only that one is shown', async () => {
    await befriend();
    const a = await phone(ana);
    await send(a, ana, ben.pets[0]!, { body: 'private words' });
    const { data } = await send(a, ana, ben.pets[0]!, { body: 'bad words' });
    await ben.call('post', '/reports').send({ target: 'MESSAGE', targetId: data.id, reason: 'HARASSMENT' }).expect(204);
    const cookie = await adminCookie('MODERATOR');
    const queue = await api('get', '/admin/reports').set('Cookie', cookie).expect(200);
    expect(queue.body.data[0].preview).toMatchObject({ text: 'bad words', name: 'Ana 1' });
    expect(JSON.stringify(queue.body)).not.toContain('private words');
    await api('post', `/admin/reports/${queue.body.data[0].id}/resolve`).set('Cookie', cookie).send({ decision: 'HIDE', reason: 'Rude' }).expect(200);
    expect((await history(ben, data.conversationId))[0]).toMatchObject({ removed: true, body: null });
  });

  it('removes the chats of a deleted account', async () => {
    await befriend();
    const a = await phone(ana);
    await send(a, ana, ben.pets[0]!);
    await api('post', '/me/deletion', ben.accessToken).send({}).expect(204);
    await cleanup(Date.now() + 15 * 86_400_000);
    expect(await prisma.conversation.count()).toBe(0);
    expect(await prisma.message.count()).toBe(0);
  });
});
