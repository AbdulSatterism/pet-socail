import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import path from 'node:path';
import config from '@/config';

/** `public` files have a URL. `private` ones (raw uploads, documents) never do. */
export type Bucket = 'public' | 'private';

export interface StorageProvider {
  put(bucket: Bucket, key: string, body: Buffer): Promise<void>;
  get(bucket: Bucket, key: string): Promise<Buffer>;
  remove(bucket: Bucket, key: string): Promise<void>;
  /** Address for clients. A relative one belongs to the API's own address. */
  publicUrl(key: string): string;
}

const root = path.resolve(config.upload_dir);
export const PUBLIC_DIR = path.join(root, 'public');
export const FILES_PATH = '/files';

const locate = (bucket: Bucket, key: string) => {
  const base = path.join(root, bucket);
  const file = path.resolve(base, key);
  if (!file.startsWith(base + path.sep))
    throw new Error('Key leaves the storage folder');
  return file;
};

const local: StorageProvider = {
  async put(bucket, key, body) {
    const file = locate(bucket, key);
    await mkdir(path.dirname(file), { recursive: true });
    await writeFile(file, body);
  },
  get: (bucket, key) => readFile(locate(bucket, key)),
  remove: (bucket, key) => rm(locate(bucket, key), { force: true }),
  publicUrl: key => `${FILES_PATH}/${key}`,
};

// The S3 driver is added with the owner's bucket (Phase 10).
export const storage: StorageProvider = local;

export const fileUrl = (key: string | null | undefined) =>
  key ? storage.publicUrl(key) : null;
