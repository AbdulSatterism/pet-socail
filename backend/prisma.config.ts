import 'dotenv/config';
import { defineConfig } from 'prisma/config';

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: {
    path: 'prisma/migrations',
    seed: 'tsx src/DB/seed.ts',
  },
  // Not env(): "prisma generate" must also work where no database is set.
  datasource: { url: process.env.DATABASE_URL ?? '' },
});
