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
  'post.maxPerHour': 20,
  'reel.maxPerDay': 30,
  'reel.viewWindowHours': 12,
  'comment.maxPerHour': 60,
  'story.maxPerDay': 50,
  'story.hours': 24,
  'content.purgeDays': 30,
  'chat.maxPerMinute': 60,
  'chat.maxNewPerDay': 20,
  'chat.maxInRequest': 5,
  'notification.keepDays': 90,
  'feed.friend': 1.5,
  'feed.following': 1.2,
  'feed.city': 1,
  'feed.other': 0.7,
  'feed.premium': 1.25,
};
export type SettingKey = keyof typeof defaults;

const TTL_MS = 30_000;
const cache = new Map<string, { value: number; until: number }>();

/** A numeric limit or weight. A change in the database takes effect within 30 seconds. */
export const getSetting = async (key: SettingKey): Promise<number> => {
  const hit = cache.get(key);
  if (hit && hit.until > Date.now()) return hit.value;
  const row = await prisma.appSetting.findUnique({ where: { key } });
  const value = typeof row?.value === 'number' ? row.value : defaults[key];
  cache.set(key, { value, until: Date.now() + TTL_MS });
  return value;
};

export const clearSettingsCache = () => cache.clear();
