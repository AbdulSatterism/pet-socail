import argon2 from 'argon2';
import { type PetGender, prisma, type Species } from '@/util/db';
import { handleBase } from '@/app/modules/profiles/handle';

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
