import path from 'node:path';
import { defineConfig } from 'vitest/config';

// Tests use their own database and Redis index, never the development data.
const base = process.env.TEST_DATABASE_SERVER ?? 'postgresql://barksocial:barksocial@127.0.0.1:5442';
const redis = process.env.TEST_REDIS_SERVER ?? 'redis://127.0.0.1:6389';

export default defineConfig({
  resolve: { alias: { '@': path.resolve(import.meta.dirname, 'src') } },
  test: {
    include: ['tests/**/*.test.ts'],
    globalSetup: ['tests/globalSetup.ts'],
    // Files share one database, so they run one after another.
    fileParallelism: false,
    env: {
      NODE_ENV: 'test',
      LOG_LEVEL: 'silent',
      DATABASE_URL: `${base}/barksocial_test`,
      REDIS_URL: `${redis}/15`,
      CORS_ORIGINS: 'http://localhost:3000',
      JWT_ACCESS_SECRET: 'test-access-secret-0123456789-abcdef',
      JWT_ADMIN_SECRET: 'test-admin-secret-0123456789-abcdefg',
      SMTP_HOST: '127.0.0.1',
      SMTP_PORT: '1035',
      EMAIL_FROM: 'BarkSocial <no-reply@barksocial.test>',
    },
  },
});
