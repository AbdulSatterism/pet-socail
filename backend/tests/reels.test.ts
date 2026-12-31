import { execFile } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { promisify } from 'node:util';
import ffmpegStatic from 'ffmpeg-static';
import request from 'supertest';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import app from '@/app';
import { processVideo } from '@/app/modules/media/video.processor';
import { closeQueues } from '@/queues';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { api, cleanData, makeOwner, type Owner } from './helpers';

const run = promisify(execFile);
const ffmpeg = ffmpegStatic as string;

let dir: string;
let ana: Owner;
let ben: Owner;

beforeEach(async () => {
  await cleanData();
  ana = await makeOwner('Ana', 1);
  ben = await makeOwner('Ben', 1);
});
afterAll(async () => {
  await closeQueues();
  redis.disconnect();
  await prisma.$disconnect();
  if (dir) await rm(dir, { recursive: true, force: true });
});

/** A real small MP4 made with ffmpeg, so the pipeline runs for true. */
const makeVideo = async (seconds: number, withAudio = false) => {
  dir ??= await mkdtemp(path.join(tmpdir(), 'reels-'));
  const out = path.join(dir, `${randomUUID()}.mp4`);
  const args = [
    '-y',
    '-f',
    'lavfi',
    '-i',
    `testsrc=duration=${seconds}:size=240x320:rate=10`,
    ...(withAudio
      ? ['-f', 'lavfi', '-i', `sine=frequency=800:duration=${seconds}`]
      : []),
    '-pix_fmt',
    'yuv420p',
    ...(withAudio ? ['-shortest'] : []),
    out,
  ];
  await run(ffmpeg, args, { maxBuffer: 10 * 1024 * 1024 });
  return readFile(out);
};

/** Uploads bytes as a VIDEO through the real presign + upload + complete calls. */
const uploadVideo = async (owner: Owner, bytes: Buffer, coverMs?: number) => {
  const sent = await api('post', '/media/presign', owner.accessToken)
    .send({ type: 'VIDEO', sizeBytes: bytes.length })
    .expect(201);
  const id = sent.body.data.id as string;
  await request(app)
    .put(sent.body.data.uploadUrl)
    .set('Content-Type', 'video/mp4')
    .send(bytes)
    .expect(204);
  await api('post', `/media/${id}/complete`, owner.accessToken)
    .send(coverMs === undefined ? {} : { coverMs })
    .expect(200);
  return id;
};

const follow = (who: Owner, whom: Owner) =>
  who.call('put', `/profiles/${whom.pets[0]}/follow`).expect(200);

describe('reel upload and playback', () => {
  it('turns a real video into a playable reel that follows the feed', async () => {
    const videoId = await uploadVideo(ana, await makeVideo(1, true), 500);

    // The reel is created while the video is still processing.
    const reelId = randomUUID();
    const created = await ana.call('post', '/reels')
      .send({ id: reelId, caption: 'My #first reel', videoId })
      .expect(201);
    expect(created.body.data.kind).toBe('REEL');
    expect(created.body.data.video.status).toBe('PROCESSING');
    expect(created.body.data.publishedAt).toBeNull();

    // A follower cannot see it yet.
    await follow(ben, ana);
    expect((await ben.call('get', '/reels').expect(200)).body.data).toHaveLength(
      0,
    );

    await processVideo(videoId);

    const reel = (await ana.call('get', `/posts/${reelId}`).expect(200)).body
      .data;
    expect(reel.video.status).toBe('READY');
    expect(reel.video.url).toMatch(/\.mp4$/);
    expect(reel.video.poster).toMatch(/\.webp$/);
    expect(reel.video.durationMs).toBeGreaterThan(0);
    expect(reel.publishedAt).not.toBeNull();

    // Now the follower sees it in the ranked reels feed, and the tag works.
    const feed = (await ben.call('get', '/reels').expect(200)).body.data;
    expect(feed.map((r: { id: string }) => r.id)).toContain(reelId);
    const tagged = (
      await ben.call('get', '/hashtags/first/posts').expect(200)
    ).body.data;
    expect(tagged.map((r: { id: string }) => r.id)).toContain(reelId);
  });

  it('counts a view once per viewer and never the author', async () => {
    const videoId = await uploadVideo(ana, await makeVideo(1));
    const reelId = randomUUID();
    await ana.call('post', '/reels').send({ id: reelId, videoId }).expect(201);
    await processVideo(videoId);
    await follow(ben, ana);

    // The author's own view does not count.
    await ana.call('post', `/reels/${reelId}/view`).expect(200);
    expect(
      (await ana.call('get', `/posts/${reelId}`).expect(200)).body.data
        .viewCount,
    ).toBe(0);

    // A viewer counts once, however many times they watch within the window.
    await ben.call('post', `/reels/${reelId}/view`).expect(200);
    const after = (await ben.call('post', `/reels/${reelId}/view`).expect(200))
      .body.data;
    expect(after.viewCount).toBe(1);
  });

  it('lets a viewer give a paw and save a reel', async () => {
    const videoId = await uploadVideo(ana, await makeVideo(1));
    const reelId = randomUUID();
    await ana.call('post', '/reels').send({ id: reelId, videoId }).expect(201);
    await processVideo(videoId);
    await follow(ben, ana);

    const pawed = (await ben.call('put', `/posts/${reelId}/paw`).expect(200))
      .body.data;
    expect(pawed.pawed).toBe(true);
    expect(pawed.reactionCount).toBe(1);
    const saved = (await ben.call('put', `/posts/${reelId}/save`).expect(200))
      .body.data;
    expect(saved.saved).toBe(true);
  });

  it('shows a reel still processing on the author own profile only', async () => {
    const videoId = await uploadVideo(ana, await makeVideo(1));
    const reelId = randomUUID();
    await ana.call('post', '/reels').send({ id: reelId, videoId }).expect(201);
    await follow(ben, ana);

    const own = (
      await ana.call('get', `/profiles/${ana.pets[0]}/reels`).expect(200)
    ).body.data;
    expect(own.map((r: { id: string }) => r.id)).toContain(reelId);

    const others = (
      await ben.call('get', `/profiles/${ana.pets[0]}/reels`).expect(200)
    ).body.data;
    expect(others).toHaveLength(0);
  });
});

describe('a video that will not process', () => {
  it('marks a non-video FAILED with a reason and can be retried', async () => {
    const videoId = await uploadVideo(ana, Buffer.from('this is not a video'));
    await expect(processVideo(videoId)).rejects.toThrow(/not a usable video/i);

    const failed = (await api('get', `/media/${videoId}`, ana.accessToken)
      .expect(200)).body.data;
    expect(failed.status).toBe('FAILED');

    // The raw bytes are kept, so a retry resets it to processing.
    const retried = (await api('post', `/media/${videoId}/retry`, ana.accessToken)
      .expect(200)).body.data;
    expect(retried.status).toBe('PROCESSING');
  });

  it('refuses a video longer than 60 seconds while processing', async () => {
    const videoId = await uploadVideo(ana, await makeVideo(61));
    await expect(processVideo(videoId)).rejects.toThrow(/60 seconds/i);
    const media = await prisma.media.findUnique({ where: { id: videoId } });
    expect(media?.status).toBe('FAILED');
  });

  it('refuses to presign a video over the size limit', async () => {
    await api('post', '/media/presign', ana.accessToken)
      .send({ type: 'VIDEO', sizeBytes: 100 * 1024 * 1024 + 1 })
      .expect(400);
    await api('post', '/media/presign', ana.accessToken)
      .send({ type: 'IMAGE', sizeBytes: 11 * 1024 * 1024 })
      .expect(400);
  });
});
