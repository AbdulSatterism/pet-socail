import { randomUUID } from 'node:crypto';
import request from 'supertest';
import sharp from 'sharp';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import app from '@/app';
import { processImage } from '@/app/modules/media/image.processor';
import { type Candidate, mixAuthors, scoreOf } from '@/app/modules/posts/feed.service';
import { tagsIn } from '@/app/modules/posts/hashtags';
import { repairCounters } from '@/app/modules/social/counters';
import { closeQueues } from '@/queues';
import { cleanup } from '@/queues/cleanup';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { storage } from '@/util/storage';
import { adminCookie, api, cleanData, makeOwner, type Owner } from './helpers';

let ana: Owner;
let ben: Owner;
const DAY = 86_400_000;

beforeEach(async () => {
  await cleanData();
  await prisma.hashtag.deleteMany();
  ana = await makeOwner('Ana', 2);
  ben = await makeOwner('Ben', 2);
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

/** A finished picture without going through the queue. */
const ready = async (owner: Owner) => {
  const id = randomUUID();
  const [key, thumbKey] = [`img/${id}/1080.webp`, `img/${id}/320.webp`];
  await storage.put('public', key, Buffer.from('x'));
  await storage.put('public', thumbKey, Buffer.from('x'));
  await prisma.media.create({
    data: { id, uploaderId: owner.userId, type: 'IMAGE', status: 'READY', key, thumbKey, width: 9, height: 9 },
  });
  return id;
};
const publish = (owner: Owner, body: object = {}, pet = 0) =>
  owner.as(pet)('post', '/posts').send({ id: randomUUID(), caption: 'Hello', ...body });
const post = async (owner: Owner, body: object = {}, pet = 0) =>
  (await publish(owner, body, pet).expect(201)).body.data as { id: string };
const story = async (owner: Owner) => {
  const id = randomUUID();
  await owner.call('post', '/stories').send({ id, mediaId: await ready(owner) }).expect(201);
  return id;
};
const follow = (who: Owner, whom: Owner) =>
  who.call('put', `/profiles/${whom.pets[0]}/follow`).expect(200);
const befriend = async (a: Owner, b: Owner) => {
  await a.call('put', `/profiles/${b.pets[0]}/friend`).expect(200);
  await b.call('post', `/requests/friends/${a.pets[0]}/accept`).expect(200);
};
const feed = async (who: Owner, query = '') =>
  ((await who.call('get', `/feed${query}`).expect(200)).body.data as { id: string }[]).map(p => p.id);
const expectNoDrift = async () => expect(await repairCounters()).toBe(0);
const hide = async (type: string, id: string, action = 'hide') =>
  api('post', `/admin/content/${type}/${id}/${action}`)
    .set('Cookie', await adminCookie('MODERATOR'))
    .send({ reason: 'Not allowed' });

describe('publishing', () => {
  it('keeps ten pictures in order and strips GPS from a real upload', async () => {
    const photo = await sharp({ create: { width: 40, height: 30, channels: 3, background: '#f00' } })
      .withExif({ IFD0: { Make: 'SecretCam' }, IFD3: { GPSLatitudeRef: 'N', GPSLatitude: '23/1 46/1 0/1' } })
      .jpeg()
      .toBuffer();
    const sent = await api('post', '/media/presign', ana.accessToken).send({ type: 'IMAGE', sizeBytes: photo.length });
    const real = sent.body.data.id as string;
    await request(app).put(sent.body.data.uploadUrl).set('Content-Type', 'image/jpeg').send(photo).expect(204);
    await api('post', `/media/${real}/complete`, ana.accessToken).expect(200);
    await publish(ana, { mediaIds: [real] }).expect(409); // still processing
    await processImage(real);

    const mediaIds = [real, ...(await Promise.all(Array.from({ length: 9 }, () => ready(ana))))].reverse();
    const made = (await publish(ana, { mediaIds }).expect(201)).body.data;
    expect(made.pictures.map((p: { id: string }) => p.id)).toEqual(mediaIds);
    for (const url of [made.pictures[9].url, made.pictures[9].thumbUrl]) {
      const file = (await request(app).get(url).expect(200)).body as Buffer;
      expect((await sharp(file).metadata()).exif).toBeUndefined();
      expect(file.includes('SecretCam')).toBe(false);
    }
    await publish(ana, { mediaIds: [real] }).expect(409); // used already
    await publish(ben, { mediaIds: [await ready(ana)] }).expect(409); // not his
    await publish(ana, { mediaIds: Array.from({ length: 11 }, () => randomUUID()) }).expect(400);
    await publish(ana, { caption: ' ' }).expect(400);
    await follow(ben, ana);
    expect(await feed(ben)).toEqual([made.id]);
  });

  it('makes one post when the same one is sent again, also at the same moment', async () => {
    const body = { id: randomUUID(), caption: 'Once #one', mediaIds: [await ready(ana)] };
    const all = await Promise.all([publish(ana, body), publish(ana, body)]);
    expect(all.map(r => r.status)).toEqual([201, 201]);
    await publish(ana, body).expect(201);
    expect(await prisma.post.count()).toBe(1);
    await publish(ben, body).expect(409);
    await expectNoDrift();
  });

  it('counts hashtags, and lists posts by tag and by text', async () => {
    expect(tagsIn('#Dhaka #dhaka #মিনি_বিড়াল no#tag # #a-b')).toEqual(['dhaka', 'মিনি_বিড়াল', 'tag', 'a']);
    const { id } = await post(ana, { caption: 'Zoomies #Dhaka #Fun' });
    await post(ana, { caption: 'Nap #dhaka' });
    const ids = async (path: string) =>
      ((await ben.call('get', path).expect(200)).body.data as { id: string }[]).map(p => p.id);
    expect(await ids('/hashtags/DHAKA/posts')).toHaveLength(2);
    expect(await ids('/search/posts?q=zoom')).toEqual([id]);
    await ana.call('patch', `/posts/${id}`).send({ caption: 'Zoomies' }).expect(200);
    expect(await ids('/hashtags/dhaka/posts')).toHaveLength(1);
    expect(await prisma.hashtag.findUnique({ where: { tag: 'fun' } })).toMatchObject({ postCount: 0 });
    await expectNoDrift();
  });

  it('lets only the author edit and delete', async () => {
    const { id } = await post(ana);
    await ben.call('patch', `/posts/${id}`).send({ caption: 'x' }).expect(403);
    await ana.as(1)('delete', `/posts/${id}`).expect(403);
    const edited = await ana.call('patch', `/posts/${id}`).send({ caption: 'New' }).expect(200);
    expect(edited.body.data).toMatchObject({ caption: 'New', edited: true });
    await ana.call('patch', `/posts/${id}`).send({ caption: '' }).expect(400);
    await ana.call('delete', `/posts/${id}`).expect(204);
    await ana.call('get', `/posts/${id}`).expect(404);
    expect(await feed(ana)).toEqual([]);
    await expectNoDrift();
  });
});

describe('who sees a post', () => {
  it('follows the audience, privacy, friendship and blocks', async () => {
    const eve = await makeOwner('Eve');
    const all = {
      PUBLIC: (await post(ana)).id,
      FOLLOWERS: (await post(ana, { visibility: 'FOLLOWERS' })).id,
      FRIENDS: (await post(ana, { visibility: 'FRIENDS' })).id,
    };
    const sees = async (who: Owner) => {
      const seen: string[] = [];
      for (const [name, id] of Object.entries(all)) {
        if ((await who.call('get', `/posts/${id}`)).status === 200) seen.push(name);
      }
      const list = (await who.call('get', `/profiles/${ana.pets[0]}/posts`)).body.data;
      expect(list).toHaveLength(seen.length);
      expect(await feed(who)).toHaveLength(seen.length);
      return seen;
    };
    expect(await sees(eve)).toEqual(['PUBLIC']);
    await follow(eve, ana);
    expect(await sees(eve)).toEqual(['PUBLIC', 'FOLLOWERS']);
    await befriend(ben, ana);
    expect(await sees(ben)).toEqual(['PUBLIC', 'FOLLOWERS', 'FRIENDS']);
    expect(await sees(ana)).toHaveLength(3);

    await api('patch', `/me/profiles/${ana.pets[0]}`, ana.accessToken).send({ isPrivate: true });
    await eve.call('delete', `/profiles/${ana.pets[0]}/follow`);
    expect(await sees(eve)).toEqual([]);
    expect(await sees(ben)).toHaveLength(3);

    await ana.call('post', `/profiles/${ben.pets[0]}/block`).expect(204);
    expect((await ben.call('get', `/posts/${all.PUBLIC}`)).status).toBe(404);
    expect(await feed(ben)).toEqual([]);
  });

  it('shows shared pages for public posts only, and escapes the text', async () => {
    const { id } = await post(ana, { caption: '<script>alert(1)</script>' });
    const page = await request(app).get(`/share/p/${id}`).expect(200);
    expect(page.text).toContain('Ana 1');
    expect(page.text).not.toContain('<script>');
    const secret = await post(ana, { visibility: 'FOLLOWERS', caption: 'secret' });
    const closed = await request(app).get(`/share/p/${secret.id}`).expect(404);
    expect(closed.text).not.toContain('secret');
    await request(app).get('/share/p/nonsense').expect(404);
    expect((await ana.call('get', `/posts/${secret.id}`)).body.data.shareUrl).toBeNull();
  });
});

describe('feed', () => {
  const weights = { friend: 1.5, following: 1.2, city: 1, other: 0.7, premium: 1.25 };
  const now = Date.now();
  const candidate = (extra: Partial<Candidate>): Candidate => ({
    id: 'x', authorId: 'a', paws: 0, comments: 0, publishedAt: new Date(now), affinity: 'other', premium: false, ...extra,
  });

  it('scores as the plan says', () => {
    const score = (extra: Partial<Candidate>) => scoreOf(candidate(extra), weights, now);
    expect(score({ paws: 4, comments: 3, affinity: 'friend', premium: true, publishedAt: new Date(now - 6 * 3_600_000) }))
      .toBeCloseTo(((1 + Math.log(11)) * 1.5 * 1.25) / 8 ** 1.3, 10);
    expect(score({ affinity: 'friend' })).toBeGreaterThan(score({ affinity: 'following' }));
  });

  it('never shows three in a row by one author while others are left', () => {
    const mixed = mixAuthors([...'aaaaabcaa'].map(authorId => ({ authorId })));
    expect(mixed.map(m => m.authorId).join('')).toBe('aabaacaaa');
  });

  it('pages without gaps or repeats while new paws change the ranking', async () => {
    for (let i = 0; i < 5; i++) {
      await post(ana, { caption: `a${i}` });
      await post(ben, { caption: `b${i}` });
    }
    const seen: { id: string }[] = [];
    let cursor: string | null = null;
    do {
      const url: string = `/feed?limit=3${cursor ? `&cursor=${cursor}` : ''}`;
      const res = await ana.call('get', url).expect(200);
      seen.push(...res.body.data);
      cursor = res.body.meta.nextCursor;
      const last = res.body.data.at(-1);
      if (last) await ben.call('put', `/posts/${last.id}/paw`).expect(200);
    } while (cursor);
    expect(seen).toHaveLength(10);
    expect(new Set(seen.map(p => p.id)).size).toBe(10);
  });

  it('leaves out muted profiles', async () => {
    await post(ben);
    await ana.call('put', `/profiles/${ben.pets[0]}/mute`).expect(200);
    expect(await feed(ana)).toEqual([]);
  });
});

describe('paws and saves', () => {
  it('count once per pet, can be undone and are correct afterwards', async () => {
    const { id } = await post(ana);
    const all = await Promise.all([1, 2, 3].map(() => ben.call('put', `/posts/${id}/paw`)));
    expect(all.map(r => r.status)).toEqual([200, 200, 200]);
    await ben.as(1)('put', `/posts/${id}/paw`).expect(200);
    const saved = await ben.call('put', `/posts/${id}/save`).expect(200);
    expect(saved.body.data).toMatchObject({ reactionCount: 2, pawed: true, saved: true });
    expect((await ana.call('get', `/posts/${id}/paws`)).body.data).toHaveLength(2);
    expect((await ben.call('get', '/saved')).body.data).toHaveLength(1);
    expect((await ben.as(1)('get', '/saved')).body.data).toEqual([]);
    const undone = await ben.call('delete', `/posts/${id}/paw`).expect(200);
    expect(undone.body.data).toMatchObject({ reactionCount: 1, pawed: false });
    await ben.call('delete', `/posts/${id}/save`).expect(200);
    await expectNoDrift();
  });
});

describe('comments', () => {
  const say = (who: Owner, postId: string, body: object = {}) =>
    who.call('post', `/posts/${postId}/comments`).send({ id: randomUUID(), body: 'Nice', ...body });

  it('have one level of replies and correct numbers', async () => {
    const { id } = await post(ana);
    const first = (await say(ben, id).expect(201)).body.data;
    const reply = (await say(ana, id, { parentId: first.id }).expect(201)).body.data;
    const deep = (await say(ben, id, { parentId: reply.id }).expect(201)).body.data;
    expect(deep.parentId).toBe(first.id);
    const same = { id: randomUUID(), body: 'Twice' };
    await say(ben, id, same).expect(201);
    await say(ben, id, same).expect(201);

    const list = (await ana.call('get', `/posts/${id}/comments`)).body.data;
    expect(list.map((c: { body: string; replyCount: number }) => [c.body, c.replyCount])).toEqual([['Twice', 0], ['Nice', 2]]);
    const replies = (await ana.call('get', `/comments/${first.id}/replies`)).body.data;
    expect(replies.map((r: { id: string }) => r.id)).toEqual([reply.id, deep.id]);
    expect((await ana.call('get', `/posts/${id}`)).body.data.commentCount).toBe(4);
    const pawed = await ana.call('put', `/comments/${first.id}/paw`).expect(200);
    expect(pawed.body.data).toMatchObject({ reactionCount: 1, pawed: true });

    // The post's author may delete a comment; its replies go too.
    const eve = await makeOwner('Eve');
    await eve.call('delete', `/comments/${first.id}`).expect(403);
    await ana.call('delete', `/comments/${first.id}`).expect(204);
    expect((await ana.call('get', `/posts/${id}`)).body.data.commentCount).toBe(1);
    await expectNoDrift();
  });

  it('can be closed, and need a visible post', async () => {
    const { id } = await post(ana);
    await ana.call('patch', `/posts/${id}`).send({ commentsLocked: true }).expect(200);
    expect((await say(ben, id).expect(403)).body.error.code).toBe('COMMENTS_LOCKED');
    await say(ana, id).expect(201);
    const secret = await post(ana, { visibility: 'FRIENDS' });
    await say(ben, secret.id).expect(404);
    const other = await post(ana);
    const foreign = (await say(ben, other.id).expect(201)).body.data;
    await say(ana, id, { parentId: foreign.id }).expect(404);
  });

  it('of a blocked owner disappear', async () => {
    const eve = await makeOwner('Eve');
    const { id } = await post(eve);
    await say(ben, id).expect(201);
    await ana.call('post', `/profiles/${ben.pets[0]}/block`).expect(204);
    expect((await ana.call('get', `/posts/${id}/comments`)).body.data).toEqual([]);
    expect((await eve.call('get', `/posts/${id}/comments`)).body.data).toHaveLength(1);
  });
});

describe('stories', () => {
  const row = async (who: Owner) => (await who.call('get', '/stories').expect(200)).body.data;

  it('show to followers, count viewers once and tell only the author', async () => {
    const id = await story(ana);
    expect(await row(ben)).toEqual([]);
    await follow(ben, ana);
    expect((await row(ben))[0].stories[0]).toMatchObject({ id, seen: false, viewCount: null });
    await ben.call('post', `/stories/${id}/view`).expect(204);
    await ben.call('post', `/stories/${id}/view`).expect(204);
    await ana.call('post', `/stories/${id}/view`).expect(204);
    expect((await ben.call('put', `/stories/${id}/paw`).expect(200)).body.data).toMatchObject({ seen: true, pawed: true });
    expect((await row(ana))[0].stories[0].viewCount).toBe(1);
    const viewers = (await ana.call('get', `/stories/${id}/viewers`).expect(200)).body.data;
    expect(viewers).toEqual([expect.objectContaining({ name: 'Ben 1', pawed: true })]);
    await ben.call('get', `/stories/${id}/viewers`).expect(403);
    await ben.call('delete', `/stories/${id}`).expect(403);
  });

  it('put own and new ones first', async () => {
    const eve = await makeOwner('Eve');
    for (const o of [ben, eve]) await follow(ana, o);
    await story(eve);
    const seen = await story(ben);
    await ana.call('post', `/stories/${seen}/view`);
    await story(ana);
    const names = (await row(ana)).map((g: { author: { name: string } }) => g.author.name);
    expect(names).toEqual(['Ana 1', 'Eve 1', 'Ben 1']);
  });

  it('disappear when they expire, and their files a day later', async () => {
    await follow(ben, ana);
    const id = await story(ana);
    const { key } = await prisma.media.findFirstOrThrow({ where: { storyId: id } });
    await prisma.story.update({ where: { id }, data: { expiresAt: new Date(Date.now() - 1000) } });
    expect(await row(ben)).toEqual([]);
    expect(await row(ana)).toEqual([]);
    expect((await ben.call('get', `/profiles/${ana.pets[0]}/stories`)).body.data).toEqual([]);
    await ben.call('post', `/stories/${id}/view`).expect(404);
    await cleanup();
    expect(await prisma.story.count()).toBe(1);
    await cleanup(Date.now() + DAY);
    expect(await prisma.story.count()).toBe(0);
    await expect(storage.get('public', key)).rejects.toThrow();
  });

  it('of a private profile stay with its followers', async () => {
    await api('patch', `/me/profiles/${ana.pets[0]}`, ana.accessToken).send({ isPrivate: true });
    const id = await story(ana);
    await ben.call('post', `/stories/${id}/view`).expect(404);
  });
});

describe('moderation of content', () => {
  it('takes a hidden post out of every list and brings it back', async () => {
    await follow(ben, ana);
    const { id } = await post(ana, { caption: 'Bad #tag' });
    await ben.call('put', `/posts/${id}/save`);
    const lists = ['/feed', '/saved', '/hashtags/tag/posts', '/search/posts?q=bad', `/profiles/${ana.pets[0]}/posts`];
    const lengths = async (who: Owner) =>
      Promise.all(lists.map(async l => (await who.call('get', l).expect(200)).body.data.length));
    expect(await lengths(ben)).toEqual([1, 1, 1, 1, 1]);

    expect((await hide('POST', id)).status).toBe(200);
    expect(await lengths(ben)).toEqual([0, 0, 0, 0, 0]);
    expect(await lengths(ana)).toEqual([0, 0, 0, 0, 0]);
    await ben.call('get', `/posts/${id}`).expect(404);
    await request(app).get(`/share/p/${id}`).expect(404);
    expect((await hide('POST', id)).status).toBe(409);
    await expectNoDrift();
    expect((await hide('POST', id, 'restore')).status).toBe(200);
    expect(await lengths(ben)).toEqual([1, 1, 1, 1, 1]);
    await expectNoDrift();
  });

  it('hides a comment with its replies', async () => {
    const { id } = await post(ana);
    const say = async (body: object) =>
      (await ben.call('post', `/posts/${id}/comments`).send({ id: randomUUID(), body: 'Rude', ...body })).body.data;
    const comment = await say({});
    const reply = await say({ parentId: comment.id });
    expect((await hide('COMMENT', comment.id)).status).toBe(200);
    expect((await ana.call('get', `/posts/${id}/comments`)).body.data).toEqual([]);
    await ana.call('put', `/comments/${reply.id}/paw`).expect(404);
    expect((await ana.call('get', `/posts/${id}`)).body.data.commentCount).toBe(0);
    await expectNoDrift();
  });

  it('accepts reports about posts, comments and stories, and hides from the report', async () => {
    const { id } = await post(ana);
    const running = await story(ana);
    for (const [target, targetId] of [['POST', id], ['STORY', running]]) {
      await ben.call('post', '/reports').send({ target, targetId, reason: 'SCAM' }).expect(204);
      await ana.as(1)('post', '/reports').send({ target, targetId, reason: 'SCAM' }).expect(400);
    }
    const cookie = await adminCookie('MODERATOR');
    const queue = await api('get', '/admin/reports').set('Cookie', cookie).expect(200);
    const open = queue.body.data as { id: string; target: string; preview: { pictures: object[] } }[];
    expect(open.map(r => r.target).sort()).toEqual(['POST', 'STORY']);
    const about = open.find(r => r.target === 'STORY')!;
    expect(about.preview.pictures).toHaveLength(1);
    const done = await api('post', `/admin/reports/${about.id}/resolve`)
      .set('Cookie', cookie)
      .send({ decision: 'HIDE', reason: 'Not allowed' })
      .expect(200);
    expect(done.body.data.preview.hidden).toBe(true);
    await ben.call('post', `/stories/${running}/view`).expect(404);
    const list = await api('get', '/admin/content?type=STORY&status=HIDDEN').set('Cookie', cookie);
    expect(list.body.data).toHaveLength(1);
    await api('get', '/admin/content').set('Cookie', await adminCookie('FINANCE')).expect(403);
  });
});

describe('cleanup of content', () => {
  it('removes deleted posts after a month, unused pictures, and all files of a deleted account', async () => {
    await prisma.session.updateMany({ data: { expiresAt: new Date(Date.now() + 99 * DAY) } });
    const mediaIds = [await ready(ana)];
    const { id } = await post(ana, { mediaIds });
    await ana.call('delete', `/posts/${id}`);
    await cleanup(Date.now() + 29 * DAY);
    expect(await prisma.post.count()).toBe(1);
    await cleanup(Date.now() + 31 * DAY);
    expect(await prisma.post.count()).toBe(0);
    expect(await prisma.media.count()).toBe(0);

    const avatar = await ready(ben);
    await api('patch', `/me/profiles/${ben.pets[0]}`, ben.accessToken).send({ avatarMediaId: avatar }).expect(200);
    const unused = await ready(ben);
    const used = await ready(ben);
    await post(ben, { mediaIds: [used] });
    await cleanup(Date.now() + 8 * DAY);
    const left = (await prisma.media.findMany()).map(m => m.id).sort();
    expect(left).toEqual([avatar, used].sort());
    expect(left).not.toContain(unused);

    await api('post', '/me/deletion', ben.accessToken).send({}).expect(204);
    await cleanup(Date.now() + 15 * DAY);
    expect(await prisma.media.count()).toBe(0);
    await expect(storage.get('public', `img/${used}/1080.webp`)).rejects.toThrow();
    await expectNoDrift();
  });
});
