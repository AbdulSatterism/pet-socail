import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { repairCounters } from '@/app/modules/social/counters';
import { closeQueues } from '@/queues';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { api, cleanData, makeOwner, type Owner } from './helpers';

let ana: Owner;
let ben: Owner;

beforeEach(async () => {
  await cleanData();
  ana = await makeOwner('Ana', 2);
  ben = await makeOwner('Ben', 2);
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

const counts = (id: string) =>
  prisma.profile.findUniqueOrThrow({
    where: { id },
    select: { followerCount: true, followingCount: true, friendCount: true },
  });
const names = (res: { body: { data: { name: string }[] } }) => res.body.data.map(p => p.name);
/** The numbers must always equal the rows. */
const expectNoDrift = async () => expect(await repairCounters()).toBe(0);

describe('acting as a profile', () => {
  it('refuses a missing, foreign or deleted profile', async () => {
    const path = `/profiles/${ben.pets[0]}`;
    expect((await api('get', path, ana.accessToken).expect(400)).body.error.code).toBe(
      'PROFILE_REQUIRED',
    );
    const foreign = await api('get', path, ana.accessToken)
      .set('X-Profile-Id', ben.pets[0]!)
      .expect(403);
    expect(foreign.body.error.code).toBe('PROFILE_NOT_OWNED');
    await api('get', path).set('X-Profile-Id', ana.pets[0]!).expect(401);
    await prisma.profile.update({ where: { id: ana.pets[0] }, data: { deletedAt: new Date() } });
    await ana.call('get', path).expect(403);
  });

  it('acts as the chosen pet, and remembers the choice', async () => {
    const [target] = ben.pets;
    await ana.as(1)('put', `/profiles/${target}/follow`).expect(200);
    expect((await ana.as(0)('get', `/profiles/${target}`)).body.data.relation.follow).toBe('NONE');
    expect((await ana.as(1)('get', `/profiles/${target}`)).body.data.relation.follow).toBe(
      'FOLLOWING',
    );
    const put = (profileId: string) =>
      api('put', '/me/active-profile', ana.accessToken).send({ profileId });
    expect((await put(ana.pets[1]!).expect(200)).body.data.activeProfileId).toBe(ana.pets[1]);
    await put(ben.pets[0]!).expect(403);
  });
});

describe('follow', () => {
  it('is instant, counts once and can be undone', async () => {
    const [target] = ben.pets as [string];
    const all = await Promise.all([1, 2, 3].map(() => ana.call('put', `/profiles/${target}/follow`)));
    expect(all.map(r => r.status)).toEqual([200, 200, 200]);
    expect(await counts(target)).toMatchObject({ followerCount: 1 });
    expect((await ben.call('get', `/profiles/${ana.pets[0]}`)).body.data.relation.followsMe).toBe(
      true,
    );
    const undone = await ana.call('delete', `/profiles/${target}/follow`).expect(200);
    expect(undone.body.data).toMatchObject({ followerCount: 0, relation: { follow: 'NONE' } });
    await ana.call('delete', `/profiles/${target}/follow`).expect(200);
    await expectNoDrift();
  });

  it('waits for a private profile, whose lists stay closed until then', async () => {
    const [target] = ben.pets as [string];
    await api('patch', `/me/profiles/${target}`, ben.accessToken).send({ isPrivate: true }).expect(200);

    const asked = await ana.call('put', `/profiles/${target}/follow`).expect(200);
    expect(asked.body.data).toMatchObject({
      relation: { follow: 'REQUESTED' },
      canSeeContent: false,
      followerCount: 0,
    });
    const closed = await ana.call('get', `/profiles/${target}/followers`).expect(403);
    expect(closed.body.error.code).toBe('PROFILE_PRIVATE');
    expect(names(await ben.call('get', '/requests/followers'))).toEqual(['Ana 1']);
    // Only the asked profile can answer.
    await ben.as(1)('post', `/requests/followers/${ana.pets[0]}/accept`).expect(404);

    await ben.call('post', `/requests/followers/${ana.pets[0]}/accept`).expect(200);
    expect(names(await ana.call('get', `/profiles/${target}/followers`).expect(200))).toEqual(['Ana 1']);
    await ben.call('post', `/requests/followers/${ana.pets[0]}/accept`).expect(404);
    await expectNoDrift();
  });

  it('lets everyone in who waited when the profile becomes public', async () => {
    const [target] = ben.pets as [string];
    const edit = (isPrivate: boolean) =>
      api('patch', `/me/profiles/${target}`, ben.accessToken).send({ isPrivate }).expect(200);
    await edit(true);
    await ana.as(0)('put', `/profiles/${target}/follow`);
    await ana.as(1)('put', `/profiles/${target}/follow`);
    await edit(false);
    expect((await counts(target)).followerCount).toBe(2);
    await expectNoDrift();
  });

  it('refuses own profiles and stops at the daily limit', async () => {
    const own = await ana.call('put', `/profiles/${ana.pets[1]}/follow`).expect(400);
    expect(own.body.error.code).toBe('OWN_PROFILE');
    await redis.set(`rl:follow:${ana.userId}`, 200, 'EX', 100);
    await ana.call('put', `/profiles/${ben.pets[0]}/follow`).expect(429);
  });
});

describe('friends', () => {
  it('goes from request to friends, with follows both ways, and back', async () => {
    const [a, b] = [ana.pets[0]!, ben.pets[0]!];
    const sent = await ana.call('put', `/profiles/${b}/friend`).expect(200);
    expect(sent.body.data.relation.friend).toBe('SENT');
    await ana.call('put', `/profiles/${b}/friend`).expect(200); // again: no second request
    expect(names(await ben.call('get', '/requests/friends'))).toEqual(['Ana 1']);
    expect(names(await ana.call('get', '/requests/sent'))).toEqual(['Ben 1']);

    const accepted = await ben.call('post', `/requests/friends/${a}/accept`).expect(200);
    expect(accepted.body.data.relation).toMatchObject({
      friend: 'FRIENDS',
      follow: 'FOLLOWING',
      followsMe: true,
    });
    expect(await counts(a)).toEqual({ followerCount: 1, followingCount: 1, friendCount: 1 });
    expect(names(await ana.call('get', `/profiles/${a}/friends`))).toEqual(['Ben 1']);

    const ended = await ana.call('delete', `/profiles/${b}/friend`).expect(200);
    expect(ended.body.data.relation).toMatchObject({ friend: 'NONE', follow: 'FOLLOWING' });
    expect((await counts(b)).friendCount).toBe(0);
    await expectNoDrift();
  });

  it('can be cancelled and declined, and asked again', async () => {
    const [a, b] = [ana.pets[0]!, ben.pets[0]!];
    await ana.call('put', `/profiles/${b}/friend`);
    await ana.call('delete', `/profiles/${b}/friend`).expect(200);
    await ben.call('post', `/requests/friends/${a}/accept`).expect(404);
    await ana.call('put', `/profiles/${b}/friend`);
    await ben.call('post', `/requests/friends/${a}/decline`).expect(200);
    expect((await ana.call('get', `/profiles/${b}`)).body.data.relation.friend).toBe('NONE');
    await ana.call('put', `/profiles/${b}/friend`).expect(200);
  });

  it('makes one friendship when both ask at the same moment', async () => {
    const [a, b] = [ana.pets[0]!, ben.pets[0]!];
    const both = await Promise.all([
      ana.call('put', `/profiles/${b}/friend`),
      ben.call('put', `/profiles/${a}/friend`),
    ]);
    expect(both.map(r => r.status)).toEqual([200, 200]);
    expect(await prisma.friendship.count()).toBe(1);
    expect(await prisma.friendRequest.count({ where: { status: 'PENDING' } })).toBe(0);
    await expectNoDrift();
  });

  it('is not for pages', async () => {
    const page = await api('post', '/me/pages', ben.accessToken)
      .send({ name: 'Paws Shop', pageCategory: 'PET_SHOP' })
      .expect(201);
    const res = await ana.call('put', `/profiles/${page.body.data.id}/friend`).expect(400);
    expect(res.body.error.code).toBe('PAGES_HAVE_NO_FRIENDS');
    await ana.call('put', `/profiles/${page.body.data.id}/follow`).expect(200);
  });
});

describe('mute', () => {
  it('is known only to the one who mutes', async () => {
    const [a, b] = [ana.pets[0]!, ben.pets[0]!];
    const muted = await ana.call('put', `/profiles/${b}/mute`).expect(200);
    expect(muted.body.data.relation.muted).toBe(true);
    const other = await ben.call('get', `/profiles/${a}`);
    expect(other.body.data.relation.muted).toBe(false);
    expect(JSON.stringify(other.body)).not.toContain(b);
    expect((await ana.call('delete', `/profiles/${b}/mute`)).body.data.relation.muted).toBe(false);
  });
});

describe('block', () => {
  it('ends every tie and hides all pets of both owners from each other', async () => {
    const eve = await makeOwner('Eve');
    const [a1, a2] = ana.pets as [string, string];
    const [b1, b2] = ben.pets as [string, string];
    // Ties between several pets, a waiting request, and both follow Eve.
    await ana.as(0)('put', `/profiles/${b1}/friend`);
    await ben.as(0)('post', `/requests/friends/${a1}/accept`).expect(200);
    await ben.as(1)('put', `/profiles/${a2}/follow`).expect(200);
    await ben.as(1)('put', `/profiles/${a2}/friend`).expect(200);
    for (const who of [ana, ben]) await who.call('put', `/profiles/${eve.pets[0]}/follow`);
    await ana.as(1)('put', `/profiles/${b2}/mute`).expect(200);

    await ana.as(1)('post', `/profiles/${b1}/block`).expect(204);

    const handles = new Map(
      (await prisma.profile.findMany()).map(p => [p.id, p.handle] as const),
    );
    for (const [viewer, others] of [[ana, ben], [ben, ana]] as const) {
      for (const pet of [0, 1]) {
        const call = viewer.as(pet);
        await Promise.all(
          others.pets.flatMap(id => [
            call('get', `/profiles/${id}`).expect(404),
            call('get', `/profiles/${handles.get(id)}`).expect(404),
            call('get', `/profiles/${id}/followers`).expect(404),
            call('put', `/profiles/${id}/follow`).expect(404),
            call('put', `/profiles/${id}/friend`).expect(404),
            call('post', '/reports')
              .send({ target: 'PROFILE', targetId: id, reason: 'SPAM' })
              .expect(404),
          ]),
        );
        const ids = others.pets.join();
        expect((await call('get', `/profiles?ids=${ids}`)).body.data).toEqual([]);
        const q = others === ben ? 'ben' : 'ana';
        expect((await call('get', `/search/profiles?q=${q}`)).body.data).toEqual([]);
        const suggested = (await call('get', '/search/suggested')).body.data as { id: string }[];
        expect(suggested.filter(p => others.pets.includes(p.id))).toEqual([]);
        for (const list of ['friends', 'followers', 'sent']) {
          expect((await call('get', `/requests/${list}`)).body.data).toEqual([]);
        }
        // A third profile's lists do not show the other side either.
        const fans = names(await call('get', `/profiles/${eve.pets[0]}/followers`).expect(200));
        expect(fans).toEqual([viewer === ana ? 'Ana 1' : 'Ben 1']);
      }
    }
    expect(names(await eve.call('get', `/profiles/${eve.pets[0]}/followers`)).sort()).toEqual([
      'Ana 1',
      'Ben 1',
    ]);
    for (const id of [a1, a2, b1, b2]) expect((await counts(id)).friendCount).toBe(0);
    await expectNoDrift();

    const blocked = (await api('get', '/blocks', ana.accessToken).expect(200)).body.data;
    expect(blocked).toEqual([
      expect.objectContaining({ userId: ben.userId, profileNames: ['Ben 1', 'Ben 2'] }),
    ]);
    expect((await api('get', '/blocks', ben.accessToken)).body.data).toEqual([]);
    // The blocked side cannot lift it.
    await api('delete', `/blocks/${ana.userId}`, ben.accessToken).expect(204);
    await ben.call('get', `/profiles/${a1}`).expect(404);

    await api('delete', `/blocks/${ben.userId}`, ana.accessToken).expect(204);
    const back = await ana.call('get', `/profiles/${b1}`).expect(200);
    expect(back.body.data.relation).toMatchObject({ friend: 'NONE', follow: 'NONE' });
  });

  it('leaves no tie behind when a follow arrives at the same moment', async () => {
    for (let i = 0; i < 5; i++) {
      await Promise.all([
        ana.call('post', `/profiles/${ben.pets[0]}/block`),
        ben.call('put', `/profiles/${ana.pets[0]}/follow`),
        ben.call('put', `/profiles/${ana.pets[1]}/friend`),
      ]);
      expect(await prisma.follow.count()).toBe(0);
      expect(await prisma.friendRequest.count({ where: { status: 'PENDING' } })).toBe(0);
      await api('delete', `/blocks/${ben.userId}`, ana.accessToken);
    }
    await expectNoDrift();
  });
});

describe('search and lists', () => {
  it('finds names, handles and owners, and takes _ and % as plain text', async () => {
    const find = async (q: string) =>
      names(await ana.call('get', `/search/profiles?q=${encodeURIComponent(q)}`).expect(200));
    expect((await find('BEN')).sort()).toEqual(['Ben 1', 'Ben 2']);
    expect(await find('@ben_2')).toEqual(['Ben 2']);
    expect((await find('Ben Owner')).sort()).toEqual(['Ben 1', 'Ben 2']);
    expect(await find('%')).toEqual([]);
    expect(await find('n_1')).toEqual(['Ben 1']);
    expect(await find('e__1')).toEqual([]);
    await ana.call('get', '/search/profiles?q=').expect(400);
    await ana.call('get', '/search/profiles?q=a&cursor=nonsense').expect(400);
  });

  it('puts popular profiles first and pages without gaps or repeats', async () => {
    await ana.call('put', `/profiles/${ben.pets[1]}/follow`);
    const seen: string[] = [];
    let cursor: string | null = null;
    do {
      const url: string = `/search/profiles?q=owner&limit=1${cursor ? `&cursor=${cursor}` : ''}`;
      const res = await ana.call('get', url).expect(200);
      seen.push(...names(res));
      cursor = res.body.meta.nextCursor;
    } while (cursor);
    expect(seen[0]).toBe('Ben 2');
    expect([...seen].sort()).toEqual(['Ana 1', 'Ana 2', 'Ben 1', 'Ben 2']);
  });

  it('pages through friends made in the same millisecond', async () => {
    const others = await Promise.all(['Cat', 'Dan', 'Eli', 'Fay', 'Gus'].map(n => makeOwner(n)));
    const me = ana.pets[0]!;
    await prisma.friendship.createMany({
      data: others.map(o => {
        const [profileAId, profileBId] = [me, o.pets[0]!].sort() as [string, string];
        return { profileAId, profileBId, createdAt: new Date(1000) };
      }),
    });
    const seen: string[] = [];
    let cursor: string | null = null;
    do {
      const url: string = `/profiles/${me}/friends?limit=2${cursor ? `&cursor=${cursor}` : ''}`;
      const res = await ana.call('get', url).expect(200);
      seen.push(...names(res));
      cursor = res.body.meta.nextCursor;
    } while (cursor);
    expect(seen.sort()).toEqual(['Cat 1', 'Dan 1', 'Eli 1', 'Fay 1', 'Gus 1']);
  });

  it('suggests nobody who is followed already', async () => {
    await ana.call('put', `/profiles/${ben.pets[0]}/follow`);
    expect(names(await ana.call('get', '/search/suggested'))).toEqual(['Ben 2']);
  });

  it('hides suspended owners', async () => {
    await prisma.user.update({ where: { id: ben.userId }, data: { status: 'SUSPENDED' } });
    await ana.call('get', `/profiles/${ben.pets[0]}`).expect(404);
    expect(names(await ana.call('get', '/search/profiles?q=ben'))).toEqual([]);
  });
});

describe('own profiles', () => {
  it('edits a pet; null and empty text clear a field', async () => {
    const edit = (id: string, body: object) =>
      api('patch', `/me/profiles/${id}`, ana.accessToken).send(body);
    const [id] = ana.pets as [string];
    const saved = await edit(id, { name: 'Milo', breed: 'Persian', bio: 'Hi', birthDate: '2024-01-02' });
    expect(saved.body.data).toMatchObject({ name: 'Milo', breed: 'Persian', birthDate: '2024-01-02' });
    const cleared = await edit(id, { breed: null, bio: '', birthDate: null });
    expect(cleared.body.data).toMatchObject({ name: 'Milo', breed: null, bio: null, birthDate: null });
    await edit(id, { name: '' }).expect(400);
    await edit(ben.pets[0]!, { name: 'Stolen' }).expect(403);
  });

  it('creates pages up to the limit; a page never counts as the first pet', async () => {
    const make = () =>
      api('post', '/me/pages', ana.accessToken).send({ name: 'Paws Shop', pageCategory: 'PET_SHOP' });
    for (let i = 0; i < 5; i++) {
      expect((await make().expect(201)).body.data).toMatchObject({ kind: 'PAGE', isPrimary: false });
    }
    expect((await make().expect(409)).body.error.code).toBe('PAGE_LIMIT');
  });
});
