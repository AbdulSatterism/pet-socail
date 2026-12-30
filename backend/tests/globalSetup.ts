import { exec } from 'node:child_process';
import { promisify } from 'node:util';
import pg from 'pg';
import type { TestProject } from 'vitest/node';

/** One test database per worker, so test files can run at the same time. */
export default async function setup(project: TestProject) {
  const url = project.config.env.DATABASE_URL;
  if (!url) throw new Error('DATABASE_URL is missing in vitest.config.ts');
  const name = new URL(url).pathname.slice(1);
  if (!name.endsWith('_test')) throw new Error(`Refusing to run tests on "${name}"`);

  const workers = Number(project.config.maxWorkers);
  const names = Array.from({ length: workers }, (_, i) => `${name}_${i + 1}`);
  const admin = new pg.Client({ connectionString: url.replace(/\/[^/]+$/, '/postgres') });
  await admin.connect();
  for (const db of names) {
    const found = await admin.query('SELECT 1 FROM pg_database WHERE datname = $1', [db]);
    if (!found.rowCount) await admin.query(`CREATE DATABASE "${db}"`);
  }
  await admin.end();

  // Applies the real migrations.
  await Promise.all(
    names.map(db =>
      promisify(exec)('npx prisma migrate deploy', {
        env: { ...process.env, DATABASE_URL: url.replace(name, db) },
      }),
    ),
  );
}
