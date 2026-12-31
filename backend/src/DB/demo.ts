import argon2 from 'argon2';
import {
  type PageCategory,
  type PetGender,
  prisma,
  type ReportReason,
  type Species,
} from '@/util/db';
import { handleBase } from '@/app/modules/profiles/handle';
import { repairCounters } from '@/app/modules/social/counters';
import { friendKey } from '@/app/modules/social/social.service';

export const DEMO_PASSWORD = 'Demo-Pets-1';

const OWNERS = [
  'Nadia Rahman',
  'Tanvir Hasan',
  'Farhana Akter',
  'Imran Chowdhury',
  'Sadia Islam',
  'Rafiq Ahmed',
  'Mitu Das',
  'Arif Hossain',
  'Nusrat Jahan',
  'Sabbir Khan',
  'Tasnim Karim',
  'Joy Saha',
  'Lamia Sultana',
  'Fahim Reza',
  'Priya Roy',
  'Zahid Iqbal',
  'Rumana Begum',
  'Shuvo Paul',
  'Anika Haque',
  'Mahin Uddin',
];

const PETS: [
  name: string,
  species: Species,
  breed: string,
  gender: PetGender,
][] = [
  ['Milo', 'CAT', 'Persian', 'MALE'],
  ['Bella', 'DOG', 'Golden Retriever', 'FEMALE'],
  ['Tuntuni', 'BIRD', 'Budgerigar', 'FEMALE'],
  ['Snowy', 'RABBIT', 'Netherland Dwarf', 'FEMALE'],
  ['Simba', 'CAT', 'Bengal', 'MALE'],
  ['Rocky', 'DOG', 'German Shepherd', 'MALE'],
  ['Luna', 'CAT', 'Siamese', 'FEMALE'],
  ['Max', 'DOG', 'Labrador', 'MALE'],
  ['Mithu', 'BIRD', 'Parakeet', 'MALE'],
  ['Coco', 'RABBIT', 'Lionhead', 'FEMALE'],
  ['Oreo', 'CAT', 'Deshi', 'MALE'],
  ['Daisy', 'DOG', 'Beagle', 'FEMALE'],
  ['Kiwi', 'BIRD', 'Lovebird', 'FEMALE'],
  ['Tiger', 'CAT', 'Deshi', 'MALE'],
  ['Lucy', 'DOG', 'Pomeranian', 'FEMALE'],
  ['Bruno', 'DOG', 'Deshi', 'MALE'],
  ['Misty', 'CAT', 'Maine Coon', 'FEMALE'],
  ['Shelly', 'OTHER', 'Turtle', 'UNKNOWN'],
  ['Leo', 'CAT', 'British Shorthair', 'MALE'],
  ['Ruby', 'BIRD', 'Cockatiel', 'FEMALE'],
  ['Buddy', 'DOG', 'Spitz', 'MALE'],
  ['Angel', 'CAT', 'Ragdoll', 'FEMALE'],
  ['Cotton', 'RABBIT', 'Angora', 'MALE'],
  ['Shadow', 'CAT', 'Bombay', 'MALE'],
  ['Honey', 'DOG', 'Cocker Spaniel', 'FEMALE'],
  ['Pepper', 'OTHER', 'Hamster', 'FEMALE'],
  ['Charlie', 'DOG', 'Lhasa Apso', 'MALE'],
  ['Kitty', 'CAT', 'Deshi', 'FEMALE'],
  ['Sunny', 'BIRD', 'Canary', 'MALE'],
  ['Bunny', 'RABBIT', 'Dutch', 'UNKNOWN'],
];

const PAGES: [
  name: string,
  category: PageCategory,
  owner: number,
  bio: string,
][] = [
  ['Paws Corner', 'PET_SHOP', 1, 'Toys, beds and leashes in Dhanmondi.'],
  ['Happy Bowl', 'FOOD_SELLER', 4, 'Fresh food for cats and dogs.'],
  ['City Vet Care', 'VET_CLINIC', 7, 'Open every day from 9 to 9.'],
  ['Second Home Shelter', 'SHELTER', 10, 'Rescue and adoption.'],
  ['Fluffy Groomers', 'GROOMER', 13, 'Bath, trim and nail care.'],
];

/** Pages, follows, friends and two reports. Does nothing when the pages exist. */
const seedDemoTies = async () => {
  const owners = await prisma.user.findMany({
    where: { email: { endsWith: '@barksocial.test', startsWith: 'owner' } },
    include: { profiles: { where: { isPrimary: true } } },
  });
  const byNumber = (n: number) =>
    owners.find(o => o.email === `owner${n}@barksocial.test`);
  const handleOf = (name: string) => `${handleBase(name, 'page')}_demo`;
  if (await prisma.profile.count({ where: { handle: handleOf(PAGES[0]![0]) } }))
    return;

  const pageIds: string[] = [];
  for (const [name, pageCategory, owner, bio] of PAGES) {
    const ownerId = byNumber(owner)?.id;
    if (!ownerId) continue;
    const page = await prisma.profile.create({
      data: {
        ownerId,
        kind: 'PAGE',
        handle: handleOf(name),
        name,
        pageCategory,
        bio,
      },
    });
    pageIds.push(page.id);
  }

  const pets = Array.from(
    { length: 20 },
    (_, i) => byNumber(i + 1)?.profiles[0],
  ).filter(p => p !== undefined);
  const minutesAgo = (n: number) => new Date(Date.now() - n * 60_000);
  for (const [i, pet] of pets.entries()) {
    const at = (step: number) => pets[(i + step) % pets.length]!;
    const follow = (followingId: string, n: number) => ({
      followerId: pet.id,
      followingId,
      approvedAt: minutesAgo(n),
      createdAt: minutesAgo(n),
    });
    await prisma.follow.createMany({
      data: [
        ...[1, 2, 5].map(step => follow(at(step).id, i * 7 + step)),
        follow(at(-1 + pets.length).id, i * 7 + 6),
        ...pageIds
          .filter((_, n) => (i + n) % 2 === 0)
          .map(id => follow(id, i * 7)),
      ],
      skipDuplicates: true,
    });
    // Neighbours are friends; the pet three places on has a request waiting.
    await prisma.friendship.createMany({
      data: friendKey(pet.id, at(1).id),
      skipDuplicates: true,
    });
    await prisma.friendRequest.create({
      data: { requesterId: pet.id, addresseeId: at(3).id },
    });
  }
  const [first, second] = [byNumber(18), byNumber(19)];
  if (first && second) {
    await prisma.report.createMany({
      data: [
        {
          reporterId: first.id,
          reason: 'SPAM',
          details: 'Sends the same text to everyone.',
        },
        {
          reporterId: second.id,
          reason: 'ANIMAL_CRUELTY',
          details: 'The bird cage looks too small.',
        },
      ].map((r, i) => ({
        ...r,
        reason: r.reason as ReportReason,
        target: 'PROFILE' as const,
        targetId: pets[i === 0 ? 5 : 8]!.id,
      })),
      skipDuplicates: true,
    });
  }
  await repairCounters();
};

/** Development data: owner1@ to owner20@barksocial.test. Skips owners that exist. */
export const seedDemo = async () => {
  const passwordHash = await argon2.hash(DEMO_PASSWORD, {
    type: argon2.argon2id,
  });
  const cities = await prisma.city.findMany({
    include: { areas: true },
    orderBy: { id: 'asc' },
  });
  const now = new Date();
  let created = 0;

  for (const [i, fullName] of OWNERS.entries()) {
    const email = `owner${i + 1}@barksocial.test`;
    if (await prisma.user.count({ where: { email } })) continue;
    const city = cities[i % 3 ? 0 : i % cities.length]!;
    // The first ten owners have two pets.
    const pets = [PETS[i]!, ...(i < 10 ? [PETS[i + 20]!] : [])];
    await prisma.$transaction(async tx => {
      const user = await tx.user.create({
        data: {
          email,
          fullName,
          passwordHash,
          cityId: city.id,
          areaId: city.areas[i % (city.areas.length || 1)]?.id,
          bio: `Happy to share my days with ${pets[0]![0]}.`,
          emailVerifiedAt: now,
          ageConfirmedAt: now,
          termsAcceptedAt: now,
        },
      });
      for (const [n, [name, species, breed, gender]] of pets.entries()) {
        const pet = await tx.profile.create({
          data: {
            ownerId: user.id,
            // A fixed ending keeps demo pets away from names that real users want.
            handle: `${handleBase(name, species)}_demo`,
            name,
            species,
            breed,
            gender,
            bio: `Hi, I am ${name}!`,
            isPrimary: n === 0,
          },
        });
        if (n === 0) {
          await tx.user.update({
            where: { id: user.id },
            data: { activeProfileId: pet.id },
          });
        }
      }
    });
    created++;
  }

  await seedDemoTies();

  // One computer runs the app, the tests and the admin, so the limits per address are higher.
  for (const [key, value] of [
    ['otp.maxPerHourPerIp', 200],
    ['login.maxPer15MinPerIp', 200],
  ] as const) {
    await prisma.appSetting.upsert({
      where: { key },
      create: { key, value },
      update: {},
    });
  }
  return created;
};
