import os from 'node:os';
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
    setupFiles: ['tests/workerEnv.ts'],
    maxWorkers: 4,
    // Password hashing is slow on purpose, and more so on a busy computer.
    testTimeout: 15_000,
    env: {
      NODE_ENV: 'test',
      LOG_LEVEL: 'silent',
      DATABASE_URL: `${base}/barksocial_test`,
      REDIS_URL: `${redis}/15`,
      CORS_ORIGINS: 'http://localhost:3000',
      JWT_ACCESS_SECRET: 'test-access-secret-0123456789-abcdef',
      JWT_ADMIN_SECRET: 'test-admin-secret-0123456789-abcdefg',
      ENCRYPTION_KEY: '11'.repeat(32),
      // The local .env must not reach Google or real phones from a test.
      GOOGLE_CLIENT_IDS: '',
      FIREBASE_CREDENTIALS_FILE: '',
      UPLOAD_DIR: path.join(os.tmpdir(), 'barksocial-test-uploads'),
      SMTP_HOST: '127.0.0.1',
      SMTP_PORT: '1035',
      EMAIL_FROM: 'BarkSocial <no-reply@barksocial.test>',
    },
  },
});
