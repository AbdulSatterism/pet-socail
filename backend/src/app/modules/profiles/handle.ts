import { randomInt } from 'node:crypto';

const RESERVED = new Set([
  'admin',
  'api',
  'barksocial',
  'help',
  'moderator',
  'official',
  'support',
  'system',
]);

/** "Mr. Milo!" becomes "mr_milo". Names without Latin letters use the fallback. */
export const handleBase = (name: string, fallback: string) => {
  const slug = name
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 20)
    .replace(/_+$/, '');
  return slug.length >= 2 ? slug : fallback.toLowerCase();
};

/** The plain name first, then the name with a random number. */
export const handleCandidates = (base: string) => [
  ...(base.length >= 3 && !RESERVED.has(base) ? [base] : []),
  ...[100, 1000, 10_000, 1_000_000, 1_000_000].map(
    max => `${base}_${randomInt(max / 10, max)}`,
  ),
];
