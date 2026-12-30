// First-time setup: env files, packages, databases, migrations and seed data.
// Safe to run again; it never overwrites an env file or resets a database.
import { execSync } from 'node:child_process';
import { copyFileSync, existsSync } from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const run = (command, folder = '.') => {
  console.log(`\n> ${command}  (${folder})`);
  execSync(command, { cwd: path.join(root, folder), stdio: 'inherit' });
};

for (const [from, to] of [
  ['backend/.env.example', 'backend/.env'],
  ['admin-dashboard/.env.example', 'admin-dashboard/.env.local'],
]) {
  if (existsSync(path.join(root, to))) continue;
  copyFileSync(path.join(root, from), path.join(root, to));
  console.log(`Created ${to}`);
}

run('docker compose up -d --wait');
run('npm ci', 'backend');
run('npm run prisma:deploy', 'backend');
run('npm run seed', 'backend');
run('npm ci', 'admin-dashboard');
run('flutter pub get', 'app-flutter');
console.log('\nReady. Next: npm run api, npm run worker, npm run admin, npm run app');
