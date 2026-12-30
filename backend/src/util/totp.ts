import { createHmac, randomBytes } from 'node:crypto';
import { safeEqual } from './crypto';

const ALPHABET = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
const STEP_SECONDS = 30;

const base32Encode = (bytes: Buffer) => {
  const bits = [...bytes].map(b => b.toString(2).padStart(8, '0')).join('');
  return (bits.match(/.{1,5}/g) ?? [])
    .map(chunk => ALPHABET[parseInt(chunk.padEnd(5, '0'), 2)])
    .join('');
};

const base32Decode = (text: string) => {
  const bits = [...text]
    .map(c => ALPHABET.indexOf(c).toString(2).padStart(5, '0'))
    .join('');
  return Buffer.from(
    (bits.match(/.{8}/g) ?? []).map(byte => parseInt(byte, 2)),
  );
};

export const newTotpSecret = () => base32Encode(randomBytes(20));

/** RFC 6238 with SHA-1, 6 digits and 30 seconds, as authenticator apps expect. */
export const totpCode = (secret: string, step: number) => {
  const counter = Buffer.alloc(8);
  counter.writeBigUInt64BE(BigInt(step));
  const hash = createHmac('sha1', base32Decode(secret))
    .update(counter)
    .digest();
  const offset = hash[hash.length - 1]! & 0xf;
  const number = (hash.readUInt32BE(offset) & 0x7fffffff) % 1_000_000;
  return String(number).padStart(6, '0');
};

export const currentStep = (now = Date.now()) =>
  Math.floor(now / 1000 / STEP_SECONDS);

/** Returns the matched time step, or null. Allows one step of clock drift each way. */
export const matchTotp = (secret: string, code: string, now = Date.now()) => {
  const step = currentStep(now);
  return (
    [step, step - 1, step + 1].find(s =>
      safeEqual(totpCode(secret, s), code),
    ) ?? null
  );
};

export const totpUrl = (secret: string, account: string) =>
  `otpauth://totp/${encodeURIComponent(`BarkSocial:${account}`)}?secret=${secret}&issuer=BarkSocial`;
