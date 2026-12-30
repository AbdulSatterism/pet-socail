import { UnrecoverableError } from 'bullmq';
import sharp from 'sharp';
import { prisma } from '@/util/db';
import { storage } from '@/util/storage';

const FORMATS = new Set(['jpeg', 'png', 'webp']);

/**
 * Makes 1080 and 320 WebP copies and deletes the original. Sharp writes no metadata
 * unless asked, so EXIF and GPS are gone. Safe to run twice.
 */
export const processImage = async (mediaId: string) => {
  const media = await prisma.media.findUnique({ where: { id: mediaId } });
  if (media?.status !== 'PROCESSING') return;

  const raw = await storage.get('private', media.key);
  let full, thumb;
  try {
    // The type comes from the bytes. The pixel limit stops decompression bombs.
    const image = () => sharp(raw, { limitInputPixels: 50_000_000 });
    const { format } = await image().metadata();
    if (!format || !FORMATS.has(format))
      throw new Error(`unsupported format ${format}`);
    const resize = (size: number) =>
      image()
        .rotate() // turns the picture as EXIF says before EXIF is dropped
        .resize(size, size, { fit: 'inside', withoutEnlargement: true })
        .webp({ quality: 82 })
        .toBuffer({ resolveWithObject: true });
    [full, thumb] = await Promise.all([resize(1080), resize(320)]);
  } catch (err) {
    await storage.remove('private', media.key);
    await prisma.media.update({
      where: { id: mediaId },
      data: { status: 'FAILED' },
    });
    // Trying a broken file again cannot help.
    throw new UnrecoverableError(
      `Not a usable image: ${(err as Error).message}`,
    );
  }

  const key = `img/${mediaId}/1080.webp`;
  const thumbKey = `img/${mediaId}/320.webp`;
  await storage.put('public', key, full.data);
  await storage.put('public', thumbKey, thumb.data);
  await prisma.media.update({
    where: { id: mediaId },
    data: {
      status: 'READY',
      key,
      thumbKey,
      width: full.info.width,
      height: full.info.height,
      sizeBytes: full.info.size,
    },
  });
  await storage.remove('private', media.key);
};
