import { createWriteStream } from 'node:fs';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import path from 'node:path';
import type { Readable } from 'node:stream';
import config from '@/config';

/** `public` files have a URL. `private` ones (raw uploads, documents) never do. */
export type Bucket = 'public' | 'private';

/** Thrown by `putStream` when the source sends more than the allowed bytes. */
export class TooLargeError extends Error {
  constructor() {
    super('The file is larger than allowed');
    this.name = 'TooLargeError';
  }
}

export interface StorageProvider {
  put(bucket: Bucket, key: string, body: Buffer): Promise<void>;
  /**
   * Streams a source to storage so large files never sit whole in memory. Returns the
   * byte count. Aborts and removes the partial file once `maxBytes` is passed.
   */
  putStream(
    bucket: Bucket,
    key: string,
    source: Readable,
    maxBytes?: number,
  ): Promise<number>;
  get(bucket: Bucket, key: string): Promise<Buffer>;
  remove(bucket: Bucket, key: string): Promise<void>;
  /**
   * Gives `fn` a real filesystem path to the stored bytes. The local driver passes
   * its own file; a remote driver (S3, later) downloads to a temp file and removes it
   * afterwards. Tools that need a path on disk (ffmpeg) use this.
   */
  withLocalFile<T>(
    bucket: Bucket,
    key: string,
    fn: (file: string) => Promise<T>,
  ): Promise<T>;
  /** Address for clients. A relative one belongs to the API's own address. */
  publicUrl(key: string): string;
}

const root = path.resolve(config.upload_dir);
export const PUBLIC_DIR = path.join(root, 'public');
export const TEMP_DIR = path.join(root, 'tmp');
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
  async putStream(bucket, key, source, maxBytes) {
    const file = locate(bucket, key);
    await mkdir(path.dirname(file), { recursive: true });
    const out = createWriteStream(file);
    let bytes = 0;
    let tooLarge = false;
    return new Promise<number>((resolve, reject) => {
      const fail = async (err: Error) => {
        out.destroy();
        await rm(file, { force: true }).catch(() => {});
        reject(err);
      };
      source.on('data', (chunk: Buffer) => {
        bytes += chunk.length;
        if (maxBytes !== undefined && bytes > maxBytes && !tooLarge) {
          // Stop storing it, but keep reading so the client finishes and gets an
          // answer, instead of a dropped connection.
          tooLarge = true;
          out.destroy();
          source.resume();
          return;
        }
        if (tooLarge) return;
        if (!out.write(chunk)) {
          source.pause();
          out.once('drain', () => source.resume());
        }
      });
      source.on('end', () => {
        if (tooLarge) return fail(new TooLargeError());
        out.end(() => resolve(bytes));
      });
      source.on('error', fail);
      out.on('error', err => {
        if (!tooLarge) fail(err);
      });
    });
  },
  get: (bucket, key) => readFile(locate(bucket, key)),
  remove: (bucket, key) => rm(locate(bucket, key), { force: true }),
  withLocalFile: (bucket, key, fn) => fn(locate(bucket, key)),
  publicUrl: key => `${FILES_PATH}/${key}`,
};

// The S3 driver is added with the owner's bucket (Phase 10).
export const storage: StorageProvider = local;

/** A unique path inside the storage temp folder, for a tool to write to. */
export const tempFile = async (ext: string) => {
  await mkdir(TEMP_DIR, { recursive: true });
  return path.join(TEMP_DIR, `${crypto.randomUUID()}${ext}`);
};

export const fileUrl = (key: string | null | undefined) =>
  key ? storage.publicUrl(key) : null;
