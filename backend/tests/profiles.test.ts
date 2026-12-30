import request from 'supertest';
import sharp from 'sharp';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import app from '@/app';
import { handleBase } from '@/app/modules/profiles/handle';
import { processImage } from '@/app/modules/media/image.processor';
import { seedPlaces } from '@/DB';
import { closeQueues, mediaQueue } from '@/queues';
import { cleanup } from '@/queues/cleanup';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { storage } from '@/util/storage';
import { api, cleanData, signUp } from './helpers';

let token = '';
let dhaka: { id: number; areas: { id: number }[] };
let sylhet: { id: number };

beforeAll(seedPlaces);
beforeEach(async () => {
  await cleanData();
  ({ accessToken: token } = await signUp('owner@example.test'));
  const cities = (await api('get', '/places/cities').expect(200)).body.data;
  dhaka = cities.find((c: { name: string }) => c.name === 'Dhaka');
  sylhet = cities.find((c: { name: string }) => c.name === 'Sylhet');
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
});

const photo = () =>
  sharp({ create: { width: 1600, height: 1200, channels: 3, background: '#ea580c' } })
    .withExif({
      IFD0: { Make: 'SecretCam' },
      IFD3: { GPSLatitudeRef: 'N', GPSLatitude: '23/1 46/1 0/1' },
    })
    .jpeg()
    .toBuffer();

const upload = async (body: Buffer) => {
  const { id, uploadUrl } = (
    await api('post', '/media/presign', token)
      .send({ type: 'IMAGE', sizeBytes: body.length })
      .expect(201)
  ).body.data;
  await request(app).put(uploadUrl).set('Content-Type', 'image/jpeg').send(body).expect(204);
  return { id: id as string, uploadUrl: uploadUrl as string };
};
const pet = (body: object = {}) =>
  api('post', '/me/pets', token).send({ name: 'Milo', species: 'CAT', ...body });

describe('owner profile', () => {
  it('moves through the setup steps', async () => {
    const saved = await api('patch', '/me', token)
      .send({ fullName: 'Nadia', cityId: dhaka.id, areaId: dhaka.areas[0]!.id, bio: ' ' })
      .expect(200);
    expect(saved.body.data).toMatchObject({ nextStep: 'PET_PROFILE', bio: null });

    const created = (await pet().expect(201)).body.data;
    const me = (await api('get', '/me', token)).body.data;
    expect(me).toMatchObject({ nextStep: 'DONE', activeProfileId: created.id });
  });

  it('needs an area only where the city has areas', async () => {
    const send = (body: object) =>
      api('patch', '/me', token).send({ fullName: 'Nadia', ...body });
    await send({ cityId: dhaka.id }).expect(400);
    await send({ cityId: sylhet.id, areaId: dhaka.areas[0]!.id }).expect(400);
    await send({ cityId: 999_999 }).expect(400);
    await send({ cityId: sylhet.id }).expect(200);
  });
});

describe('pet profile', () => {
  it('makes a handle from the name', () => {
    expect(handleBase('Mr. Milo!', 'CAT')).toBe('mr_milo');
    expect(handleBase('Zoë', 'CAT')).toBe('zoe');
    expect(handleBase('মিনি', 'CAT')).toBe('cat');
  });

  it('gives different handles to pets with one name; the first pet is primary', async () => {
    const all = await Promise.all([pet(), pet(), pet()]);
    expect(all.map(r => r.status)).toEqual([201, 201, 201]);
    const pets = all.map(r => r.body.data);
    expect(new Set(pets.map(p => p.handle)).size).toBe(3);
    expect(pets.filter(p => p.isPrimary)).toHaveLength(1);
  });

  it('checks the input and the limit', async () => {
    await pet({ name: ' ' }).expect(400);
    await pet({ species: 'DRAGON' }).expect(400);
    await pet({ birthDate: '2999-01-01' }).expect(400);
    await pet({ birthDate: '2024-02-29', traits: ['Friendly'], gender: 'MALE' }).expect(201);
    const owner = await prisma.user.findFirstOrThrow();
    await prisma.profile.createMany({
      data: Array.from({ length: 19 }, (_, i) => ({ ownerId: owner.id, handle: `x${i}`, name: 'x' })),
    });
    expect((await pet().expect(409)).body.error.code).toBe('PET_LIMIT');
  });
});

describe('picture upload', () => {
  it('makes two sizes without EXIF or GPS and deletes the original', async () => {
    const original = await photo();
    expect((await sharp(original).metadata()).exif).toBeDefined();
    const { id } = await upload(original);
    const { key } = await prisma.media.findUniqueOrThrow({ where: { id } });

    const waiting = await api('post', `/media/${id}/complete`, token).expect(200);
    expect(waiting.body.data).toMatchObject({ status: 'PROCESSING', url: null });
    await pet({ avatarMediaId: id }).expect(409);
    expect(await mediaQueue.getJob(`image-${id}`)).toBeDefined();

    await processImage(id);
    await processImage(id); // a second run changes nothing
    const ready = (await api('get', `/media/${id}`, token).expect(200)).body.data;
    expect(ready).toMatchObject({ status: 'READY', width: 1080, height: 810 });
    await expect(storage.get('private', key)).rejects.toThrow();

    for (const [url, width] of [[ready.url, 1080], [ready.thumbUrl, 320]] as const) {
      const file = await request(app).get(url).expect(200);
      expect(file.headers['content-type']).toBe('image/webp');
      const meta = await sharp(file.body).metadata();
      expect(meta.width).toBe(width);
      expect(meta.exif).toBeUndefined();
      expect(file.body.includes('SecretCam')).toBe(false);
    }
    const created = await pet({ avatarMediaId: id }).expect(201);
    expect(created.body.data.avatarUrl).toBe(ready.thumbUrl);
  });

  it('refuses a file that is not a picture, whatever its type says', async () => {
    const { id } = await upload(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg"/>'));
    await api('post', `/media/${id}/complete`, token).expect(200);
    await expect(processImage(id)).rejects.toThrow('Not a usable image');
    expect((await api('get', `/media/${id}`, token)).body.data.status).toBe('FAILED');
  });

  it('protects the upload address, the size and the pictures of others', async () => {
    await api('post', '/media/presign', token)
      .send({ type: 'IMAGE', sizeBytes: 10 * 1024 * 1024 + 1 })
      .expect(400);
    const { id, uploadUrl } = await upload(await photo());
    await request(app).put(uploadUrl.replace(/token=.*/, 'token=x')).send(Buffer.from('a')).expect(403);
    await request(app)
      .put(uploadUrl)
      .set('Content-Type', 'image/jpeg')
      .send(Buffer.alloc(10 * 1024 * 1024 + 1))
      .expect(413);

    const other = await signUp('other@example.test');
    await api('get', `/media/${id}`, other.accessToken).expect(404);
    await api('post', `/media/${id}/complete`, other.accessToken).expect(404);
  });

  it('refuses complete before the bytes arrive', async () => {
    const { id } = (
      await api('post', '/media/presign', token).send({ type: 'IMAGE', sizeBytes: 10 })
    ).body.data;
    const res = await api('post', `/media/${id}/complete`, token).expect(409);
    expect(res.body.error.code).toBe('UPLOAD_MISSING');
  });
});

describe('nightly cleanup', () => {
  it('removes old codes, ended sessions and unfinished uploads only', async () => {
    await upload(await photo());
    await cleanup();
    expect(await prisma.media.count()).toBe(1);
    expect(await prisma.session.count()).toBe(1);

    await cleanup(Date.now() + 31 * 86_400_000);
    expect(await prisma.media.count()).toBe(0);
    expect(await prisma.session.count()).toBe(0);
    expect(await prisma.otpCode.count()).toBe(0);
  });
});
