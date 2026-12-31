import { prisma } from './db';

/** Starting values. A row in AppSetting with the same key replaces them. */
const defaults = {
  'otp.maxPerHourPerEmail': 5,
  'otp.maxPerHourPerIp': 5,
  'login.maxPer15MinPerIp': 10,
  'profile.maxPets': 20,
  'profile.maxPages': 5,
  'follow.maxPerDay': 200,
  'friend.maxPerDay': 50,
  'account.deletionDays': 14,
};
export type SettingKey = keyof typeof defaults;

const TTL_MS = 30_000;
const cache = new Map<string, { value: number; until: number }>();

/** A numeric limit. A change in the database takes effect within 30 seconds. */
export const getSetting = async (key: SettingKey): Promise<number> => {
  const hit = cache.get(key);
  if (hit && hit.until > Date.now()) return hit.value;
  const row = await prisma.appSetting.findUnique({ where: { key } });
  const value = typeof row?.value === 'number' ? row.value : defaults[key];
  cache.set(key, { value, until: Date.now() + TTL_MS });
  return value;
};

export const clearSettingsCache = () => cache.clear();
