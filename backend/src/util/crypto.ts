import {
  createCipheriv,
  createDecipheriv,
  createHash,
  createHmac,
  randomBytes,
  timingSafeEqual,
} from 'node:crypto';
import config from '@/config';

const key = Buffer.from(config.encryption_key, 'hex');

export const sha256 = (value: string) =>
  createHash('sha256').update(value).digest('hex');

/** Keyed hash for short values such as 6-digit codes, which a plain hash would not protect. */
export const keyedHash = (value: string) =>
  createHmac('sha256', key).update(value).digest('hex');

export const safeEqual = (a: string, b: string) => {
  const [x, y] = [Buffer.from(a), Buffer.from(b)];
  return x.length === y.length && timingSafeEqual(x, y);
};

export const randomToken = () => randomBytes(32).toString('base64url');

/** AES-256-GCM. Output: iv.tag.data in base64url. */
export const encrypt = (text: string) => {
  const iv = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key, iv);
  const data = Buffer.concat([cipher.update(text, 'utf8'), cipher.final()]);
  return [iv, cipher.getAuthTag(), data]
    .map(b => b.toString('base64url'))
    .join('.');
};

export const decrypt = (value: string) => {
  const [iv, tag, data] = value
    .split('.')
    .map(part => Buffer.from(part, 'base64url'));
  if (!iv || !tag || !data) throw new Error('Malformed encrypted value');
  const decipher = createDecipheriv('aes-256-gcm', key, iv);
  decipher.setAuthTag(tag);
  return Buffer.concat([decipher.update(data), decipher.final()]).toString(
    'utf8',
  );
};
