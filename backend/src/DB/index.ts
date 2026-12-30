import argon2 from 'argon2';
import { AdminRole, prisma } from '@/util/db';

const CITIES: { name: string; nameBn: string; areas?: [string, string][] }[] = [
  {
    name: 'Dhaka',
    nameBn: 'ঢাকা',
    areas: [
      ['Dhanmondi', 'ধানমন্ডি'],
      ['Gulshan', 'গুলশান'],
      ['Banani', 'বনানী'],
      ['Uttara', 'উত্তরা'],
      ['Mirpur', 'মিরপুর'],
      ['Mohammadpur', 'মোহাম্মদপুর'],
      ['Bashundhara', 'বসুন্ধরা'],
      ['Motijheel', 'মতিঝিল'],
    ],
  },
  { name: 'Chattogram', nameBn: 'চট্টগ্রাম' },
  { name: 'Sylhet', nameBn: 'সিলেট' },
  { name: 'Khulna', nameBn: 'খুলনা' },
  { name: 'Rajshahi', nameBn: 'রাজশাহী' },
];

export const seedPlaces = async () => {
  for (const { name, nameBn, areas = [] } of CITIES) {
    const city = await prisma.city.upsert({
      where: { name },
      create: { name, nameBn },
      update: { nameBn },
    });
    for (const [area, areaBn] of areas) {
      await prisma.area.upsert({
        where: { cityId_name: { cityId: city.id, name: area } },
        create: { cityId: city.id, name: area, nameBn: areaBn },
        update: { nameBn: areaBn },
      });
    }
  }
};

/** Creates missing admins only; it never changes an existing password. */
export const seedAdmins = async (input: {
  email: string;
  password: string;
  allRoles: boolean;
}) => {
  const [local, domain] = input.email.toLowerCase().split('@');
  const accounts = [
    { email: `${local}@${domain}`, role: AdminRole.SUPER_ADMIN, name: 'Super Admin' },
    ...(input.allRoles
      ? [
          { email: `moderator@${domain}`, role: AdminRole.MODERATOR, name: 'Moderator' },
          { email: `support@${domain}`, role: AdminRole.SUPPORT, name: 'Support' },
          { email: `finance@${domain}`, role: AdminRole.FINANCE, name: 'Finance' },
        ]
      : []),
  ];
  const passwordHash = await argon2.hash(input.password, { type: argon2.argon2id });
  const { count } = await prisma.adminUser.createMany({
    data: accounts.map(a => ({ ...a, passwordHash })),
    skipDuplicates: true,
  });
  return count;
};
