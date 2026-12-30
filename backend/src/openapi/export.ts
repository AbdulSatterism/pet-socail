import { writeFileSync } from 'node:fs';
import '../routes';
import { redis } from '@/util/redis';
import { closeQueues } from '@/queues';
import { buildOpenApi } from './registry';

// Usage: tsx src/openapi/export.ts <file>. The admin app makes its types from this file.
const target = process.argv[2];
if (!target) throw new Error('Give the output file');
writeFileSync(target, `${JSON.stringify(buildOpenApi(), null, 2)}\n`);
redis.disconnect();
await closeQueues();
