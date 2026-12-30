// Runs before the test file loads the config: points this worker to its own data.
const worker = Number(process.env.VITEST_POOL_ID ?? 1);
process.env.DATABASE_URL += `_${worker}`;
process.env.REDIS_URL = process.env.REDIS_URL?.replace(/\/\d+$/, `/${15 - worker}`);
