import 'dotenv/config';
import { existsSync } from 'node:fs';
import { z } from 'zod';

const secret = z.string().min(32, 'must have at least 32 characters');

const list = z
  .string()
  .default('')
  .transform(v =>
    v
      .split(',')
      .map(s => s.trim())
      .filter(Boolean),
  );

export const envSchema = z
  .object({
    NODE_ENV: z
      .enum(['development', 'test', 'production'])
      .default('development'),
    HOST: z.string().default('127.0.0.1'),
    PORT: z.coerce.number().int().min(0).max(65535).default(4000),
    LOG_LEVEL: z
      .enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent'])
      .default('info'),
    DATABASE_URL: z
      .string()
      .regex(/^postgres(ql)?:\/\//, 'must be a PostgreSQL URL'),
    REDIS_URL: z.string().regex(/^rediss?:\/\//, 'must be a Redis URL'),
    CORS_ORIGINS: list,
    // Number of proxies in front of the API; needed for correct client IPs
    TRUST_PROXY: z.coerce.number().int().min(0).default(0),
    JWT_ACCESS_SECRET: secret,
    JWT_ADMIN_SECRET: secret,
    // 32 random bytes as 64 hex characters: openssl rand -hex 32
    ENCRYPTION_KEY: z
      .string()
      .regex(/^[0-9a-f]{64}$/i, 'must be 64 hex characters'),
    // Empty turns Google login off
    GOOGLE_CLIENT_IDS: list,
    // Service account file of the Firebase project. Empty: push is only logged
    FIREBASE_CREDENTIALS_FILE: z
      .string()
      .default('')
      .refine(v => !v || existsSync(v), 'is not a file that exists'),
    // Address of this API as people outside see it; used in share links
    PUBLIC_URL: z
      .url()
      .default('http://localhost:4000')
      .transform(v => v.replace(/\/+$/, '')),
    // Folder of the local storage driver
    UPLOAD_DIR: z.string().min(1).default('uploads'),
    // ffmpeg / ffprobe for video. Empty uses the bundled ffmpeg-static binaries
    FFMPEG_PATH: z.string().default(''),
    FFPROBE_PATH: z.string().default(''),
    SMTP_HOST: z.string().min(1),
    SMTP_PORT: z.coerce.number().int().positive(),
    SMTP_USER: z.string().default(''),
    SMTP_PASS: z.string().default(''),
    EMAIL_FROM: z.string().min(1),
  })
  .superRefine((env, ctx) => {
    if (env.NODE_ENV !== 'production') return;
    for (const key of ['JWT_ACCESS_SECRET', 'JWT_ADMIN_SECRET'] as const) {
      if (env[key].startsWith('change-me')) {
        ctx.addIssue({
          code: 'custom',
          path: [key],
          message: 'still has the sample value',
        });
      }
    }
    if (!env.PUBLIC_URL.startsWith('https://')) {
      ctx.addIssue({
        code: 'custom',
        path: ['PUBLIC_URL'],
        message: 'must be the public https address',
      });
    }
    if (/^0+$/.test(env.ENCRYPTION_KEY)) {
      ctx.addIssue({
        code: 'custom',
        path: ['ENCRYPTION_KEY'],
        message: 'still has the sample value',
      });
    }
  });

export type Env = z.infer<typeof envSchema>;

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  // Names and reasons only; never print the values.
  const lines = parsed.error.issues.map(
    i => `  ${i.path.join('.')}: ${i.message}`,
  );
  process.stderr.write(
    `Invalid environment. Compare .env with .env.example:\n${lines.join('\n')}\n`,
  );
  process.exit(1);
}

export const env: Env = parsed.data;
