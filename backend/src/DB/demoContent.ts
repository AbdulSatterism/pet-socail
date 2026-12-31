import { execFile } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { readFile, unlink, writeFile } from 'node:fs/promises';
import { promisify } from 'node:util';
import ffmpegStatic from 'ffmpeg-static';
import sharp from 'sharp';
import config from '@/config';
import { directKey } from '@/app/modules/chat/chat.service';
import { syncTags } from '@/app/modules/posts/hashtags';
import { repairCounters } from '@/app/modules/social/counters';
import { prisma, type Species } from '@/util/db';
import { storage, tempFile } from '@/util/storage';

const FUR = [
  '#f59e0b',
  '#a16207',
  '#78716c',
  '#e7e5e4',
  '#57534e',
  '#fdba74',
  '#94a3b8',
  '#fef3c7',
];
const SKY = ['#bae6fd', '#bbf7d0', '#fde68a', '#fecaca', '#ddd6fe', '#a5f3fc'];
const HILL = ['#4ade80', '#65a30d', '#84cc16', '#34d399', '#fb923c'];

/** A simple drawing, made here, so no picture needs a licence. */
const drawing = (species: Species, n: number, height: number) => {
  const pick = <T>(list: T[], step = 1) => list[(n * step) % list.length]!;
  const fur = pick(FUR);
  const ears = {
    CAT: `<path d="M330 420l40-190 170 120zM750 420l-40-190-170 120z" fill="${fur}"/>`,
    DOG: `<ellipse cx="330" cy="500" rx="70" ry="170" fill="${fur}" stroke="#0003" stroke-width="8"/><ellipse cx="750" cy="500" rx="70" ry="170" fill="${fur}" stroke="#0003" stroke-width="8"/>`,
    RABBIT: `<ellipse cx="440" cy="250" rx="55" ry="190" fill="${fur}"/><ellipse cx="640" cy="250" rx="55" ry="190" fill="${fur}"/>`,
    BIRD: `<path d="M500 260q40-120 80 0z" fill="${fur}"/>`,
    OTHER: `<circle cx="380" cy="360" r="70" fill="${fur}"/><circle cx="700" cy="360" r="70" fill="${fur}"/>`,
  }[species];
  const nose =
    species === 'BIRD'
      ? '<path d="M490 560h100l-50 90z" fill="#ea580c"/>'
      : '<ellipse cx="540" cy="590" rx="34" ry="24" fill="#1e293b"/><path d="M540 614v30m0 0q-40 40-80 10m80-10q40 40 80 10" stroke="#1e293b" stroke-width="10" fill="none" stroke-linecap="round"/>';
  return Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="${height}" viewBox="0 ${(1080 - height) / 2} 1080 ${height}">
<rect y="-300" width="1080" height="1700" fill="${pick(SKY)}"/>
<circle cx="${180 + ((n * 97) % 700)}" cy="150" r="80" fill="#fff" opacity=".7"/>
<ellipse cx="540" cy="1180" rx="900" ry="420" fill="${pick(HILL)}"/>
<ellipse cx="540" cy="960" rx="230" ry="260" fill="${fur}"/>${ears}
<circle cx="540" cy="530" r="235" fill="${fur}"/>
<circle cx="455" cy="500" r="34" fill="#1e293b"/><circle cx="625" cy="500" r="34" fill="#1e293b"/>
<circle cx="467" cy="488" r="11" fill="#fff"/><circle cx="637" cy="488" r="11" fill="#fff"/>${nose}
</svg>`);
};

const addPicture = async (
  uploaderId: string,
  species: Species,
  n: number,
  height: number,
  parent: { postId: string; position: number } | { storyId: string },
) => {
  const id = randomUUID();
  const full = await sharp(drawing(species, n, height))
    .webp({ quality: 80 })
    .toBuffer();
  const thumb = await sharp(full)
    .resize(320, 320, { fit: 'inside' })
    .webp()
    .toBuffer();
  const [key, thumbKey] = [`img/${id}/1080.webp`, `img/${id}/320.webp`];
  await storage.put('public', key, full);
  await storage.put('public', thumbKey, thumb);
  await prisma.media.create({
    data: {
      id,
      uploaderId,
      type: 'IMAGE',
      status: 'READY',
      key,
      thumbKey,
      width: 1080,
      height,
      sizeBytes: full.length,
      ...parent,
    },
  });
};

const CAPTIONS = [
  'Morning zoomies at Dhanmondi Lake! Met two new friends today. #DhakaPets #MorningWalks',
  'New toy, same old cardboard box. #PetLife',
  'Vet visit done. So brave today! #HealthyPets',
  'Sunbathing by the window is a full-time job.',
  'Who wants to join a playdate this Saturday? #Playdate #DhakaPets',
  'Bath day. I will not talk about it.',
  'Learned to give a paw in only three treats! #Training',
  'Rainy day, warm blanket, happy heart. #PetLife',
  'Dinner was late by two whole minutes.',
  'Best nap spot found. Do not disturb.',
];
const COMMENTS = [
  'So cute!',
  'Looks like a fun day!',
  'We were there too!',
  'Give a paw from us!',
  'What a face!',
  'Same here every day.',
];

/** 100 posts, comments, paws and saves. Does nothing when the demo pets have posts. */
export const seedDemoPosts = async () => {
  const pets = await prisma.profile.findMany({
    where: { kind: 'PET', handle: { endsWith: '_demo' } },
    orderBy: { createdAt: 'asc' },
  });
  if (
    !pets.length ||
    (await prisma.post.count({ where: { authorId: pets[0]!.id } }))
  )
    return 0;

  const now = Date.now();
  for (let n = 0; n < 100; n++) {
    const author = pets[(n * 7) % pets.length]!;
    const caption = CAPTIONS[n % CAPTIONS.length]!;
    const at = new Date(now - n * n * 60_000 * 4 - 5 * 60_000);
    const id = randomUUID();
    await prisma.$transaction(async tx => {
      await tx.post.create({
        data: {
          id,
          authorId: author.id,
          caption,
          status: 'ACTIVE',
          publishedAt: at,
          createdAt: at,
        },
      });
      await syncTags(tx, id, caption);
    });
    // Every tenth post is text only; every fourth has several pictures.
    const count = n % 10 === 9 ? 0 : n % 4 === 0 ? 3 : 1;
    for (let position = 0; position < count; position++) {
      const height = n % 3 === 0 ? 1350 : 1080;
      await addPicture(
        author.ownerId,
        author.species ?? 'OTHER',
        n * 3 + position,
        height,
        { postId: id, position },
      );
    }
    const fans = pets.filter(
      (p, i) => p.id !== author.id && (i * 5 + n) % 4 === 0,
    );
    await prisma.postReaction.createMany({
      data: fans.map(p => ({ postId: id, profileId: p.id })),
    });
    const writers = fans.slice(0, n % 5);
    let first: string | null = null;
    for (const [i, writer] of writers.entries()) {
      const comment: { id: string } = await prisma.comment.create({
        data: {
          postId: id,
          authorId: writer.id,
          body: COMMENTS[(n + i) % COMMENTS.length]!,
          // The second one answers the first.
          parentId: i === 1 ? first : null,
          createdAt: new Date(at.getTime() + (i + 1) * 60_000),
        },
      });
      first ??= comment.id;
    }
    if (fans[0])
      await prisma.savedPost.create({
        data: { postId: id, profileId: fans[0].id },
      });
  }
  await repairCounters();
  return 100;
};

/** Stories end after a day, so every run of the seed makes new ones when none are left. */
export const seedDemoStories = async () => {
  const running = { status: 'ACTIVE', expiresAt: { gt: new Date() } } as const;
  const demo = { handle: { endsWith: '_demo' } };
  if (await prisma.story.count({ where: { ...running, author: demo } }))
    return 0;
  const pets = await prisma.profile.findMany({
    where: { ...demo, kind: 'PET', isPrimary: true },
    orderBy: { createdAt: 'asc' },
    take: 8,
  });
  for (const [n, pet] of pets.entries()) {
    for (let i = 0; i <= n % 3; i++) {
      const id = randomUUID();
      const createdAt = new Date(Date.now() - (n * 20 + 30 - i * 5) * 60_000);
      await prisma.story.create({
        data: {
          id,
          authorId: pet.id,
          status: 'ACTIVE',
          caption: i === 0 ? `Hello from ${pet.name}!` : null,
          createdAt,
          expiresAt: new Date(createdAt.getTime() + 24 * 3_600_000),
        },
      });
      await addPicture(pet.ownerId, pet.species ?? 'OTHER', n * 5 + i, 1620, {
        storyId: id,
      });
    }
  }
  return pets.length;
};

const TALK = [
  'Hi! Is the playdate still on for Saturday?',
  'Yes! Dhanmondi Lake at 5 in the evening.',
  'Great, we will bring the blue ball.',
];

/** A chat between each of the first pets and its friend, and one request for the first pet. */
export const seedDemoChats = async () => {
  const pets = await prisma.profile.findMany({
    where: { handle: { endsWith: '_demo' }, kind: 'PET', isPrimary: true },
    orderBy: { createdAt: 'asc' },
    take: 8,
  });
  const first = pets[0];
  if (
    !first ||
    (await prisma.conversationMember.count({ where: { profileId: first.id } }))
  )
    return;

  const start = async (
    from: string,
    to: string,
    lines: string[],
    isRequest: boolean,
  ) => {
    const begin = Date.now() - 3 * 3_600_000;
    const at = (i: number) => new Date(begin + i * 60_000);
    await prisma.conversation.create({
      data: {
        directKey: directKey(from, to),
        startedById: from,
        isRequest,
        lastMessageAt: at(lines.length - 1),
        members: {
          create: [
            { profileId: from, lastReadAt: at(lines.length - 1) },
            { profileId: to, unreadCount: 1 },
          ],
        },
        messages: {
          create: lines.map((body, i) => ({
            senderId: i % 2 ? to : from,
            clientId: randomUUID(),
            body,
            createdAt: at(i),
          })),
        },
      },
    });
  };
  for (const [i, pet] of pets.slice(1, 4).entries()) {
    await start(pet.id, first.id, TALK.slice(0, i === 1 ? 1 : 3), i === 1);
  }
};

const run = promisify(execFile);
const ffmpegBin = config.ffmpeg_path || ffmpegStatic || 'ffmpeg';

const REEL_CAPTIONS = [
  'Zoomies in slow motion. #Reels #DhakaPets',
  'The daily stretch routine. #PetLife',
  'Waiting for dinner, a short film.',
  'Chasing the red dot, part nine. #Play',
  'Rooftop sunset with my human. #Dhaka',
  'Learning a new trick this week! #Training',
];

/**
 * ~20 short portrait reels, each a looped drawing turned into a real 720p H.264 MP4 with a
 * cover, so the vertical player and feed can be tried end to end. Does nothing once the demo
 * pets already have reels. Needs ffmpeg (bundled via ffmpeg-static).
 */
export const seedDemoReels = async () => {
  const pets = await prisma.profile.findMany({
    where: { kind: 'PET', handle: { endsWith: '_demo' } },
    orderBy: { createdAt: 'asc' },
  });
  if (
    !pets.length ||
    (await prisma.post.count({
      where: { authorId: pets[0]!.id, kind: 'REEL' },
    }))
  )
    return 0;

  const now = Date.now();
  let made = 0;
  for (let n = 0; n < 20; n++) {
    const author = pets[(n * 3) % pets.length]!;
    const species = author.species ?? 'OTHER';
    const caption = REEL_CAPTIONS[n % REEL_CAPTIONS.length]!;
    const at = new Date(now - n * 90_000 - 5 * 60_000);
    const id = randomUUID();
    const seconds = 6 + (n % 4) * 2; // 6..12s, all under the 60s limit

    // A portrait frame from the pet drawing, as the cover and the video source.
    const frame = await sharp(drawing(species, n * 11, 1920))
      .resize(720, 1280, { fit: 'cover' })
      .png()
      .toBuffer();
    const cover = await sharp(frame).webp({ quality: 80 }).toBuffer();

    const pngPath = await tempFile('.png');
    const mp4Path = await tempFile('.mp4');
    await writeFile(pngPath, frame);
    try {
      await run(
        ffmpegBin,
        [
          '-y',
          '-loop',
          '1',
          '-i',
          pngPath,
          '-t',
          String(seconds),
          '-r',
          '24',
          '-vf',
          'format=yuv420p',
          '-c:v',
          'libx264',
          '-preset',
          'veryfast',
          '-crf',
          '26',
          '-profile:v',
          'high',
          '-movflags',
          '+faststart',
          '-an',
          mp4Path,
        ],
        { maxBuffer: 10 * 1024 * 1024 },
      );
      const mp4 = await readFile(mp4Path);
      const key = `vid/${id}/720.mp4`;
      const thumbKey = `vid/${id}/cover.webp`;
      await storage.put('public', key, mp4);
      await storage.put('public', thumbKey, cover);
      await prisma.$transaction(async tx => {
        await tx.post.create({
          data: {
            id,
            authorId: author.id,
            kind: 'REEL',
            caption,
            status: 'ACTIVE',
            publishedAt: at,
            createdAt: at,
          },
        });
        await tx.media.create({
          data: {
            id: randomUUID(),
            uploaderId: author.ownerId,
            type: 'VIDEO',
            status: 'READY',
            key,
            playbackKey: key,
            thumbKey,
            width: 720,
            height: 1280,
            durationMs: seconds * 1000,
            sizeBytes: mp4.length,
            postId: id,
          },
        });
        await syncTags(tx, id, caption);
      });
      const fans = pets.filter(
        (p, i) => p.id !== author.id && (i * 3 + n) % 3 === 0,
      );
      await prisma.postReaction.createMany({
        data: fans.map(p => ({ postId: id, profileId: p.id })),
      });
      made++;
    } finally {
      await unlink(pngPath).catch(() => {});
      await unlink(mp4Path).catch(() => {});
    }
  }
  await repairCounters();
  return made;
};
