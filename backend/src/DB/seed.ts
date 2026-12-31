import { z } from 'zod';
import config from '@/config';
import { closeQueues } from '@/queues';
import { logger } from '@/shared/logger';
import { prisma } from '@/util/db';
import { redis } from '@/util/redis';
import { seedAdmins, seedPlaces } from '.';
import { seedDemo } from './demo';
import {
  seedDemoChats,
  seedDemoPosts,
  seedDemoReels,
  seedDemoStories,
} from './demoContent';

const input = z
  .object({
    SEED_ADMIN_EMAIL: z.email(),
    SEED_ADMIN_PASSWORD: z
      .string()
      .min(12)
      .refine(v => !config.is_production || !v.startsWith('ChangeMe'), {
        message: 'still has the sample value',
      }),
  })
  .parse(process.env);

await seedPlaces();
const created = await seedAdmins({
  email: input.SEED_ADMIN_EMAIL,
  password: input.SEED_ADMIN_PASSWORD,
  // Test accounts for the other roles belong on a developer's computer only.
  allRoles: !config.is_production,
});
const demoOwners = config.is_production ? 0 : await seedDemo();
const demoPosts = config.is_production ? 0 : await seedDemoPosts();
let demoReels = 0;
if (!config.is_production) {
  await seedDemoStories();
  await seedDemoChats();
  demoReels = await seedDemoReels();
}
logger.info(
  { adminsCreated: created, demoOwners, demoPosts, demoReels },
  'seed finished',
);
await closeQueues();
redis.disconnect();
await prisma.$disconnect();
