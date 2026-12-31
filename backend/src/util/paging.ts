import { z } from 'zod';
import AppError from '@/app/errors/AppError';

export const cursorQuery = z.object({
  cursor: z.string().max(300).optional(),
  limit: z.coerce.number().int().min(1).max(50).default(20),
});
export type CursorQuery = z.infer<typeof cursorQuery>;

/** A cursor holds the sort values of the last row. Clients treat it as opaque. */
export const encodeCursor = (values: (string | number)[]) =>
  Buffer.from(JSON.stringify(values)).toString('base64url');

export const decodeCursor = <T extends z.ZodType>(
  cursor: string,
  shape: T,
): z.infer<T> => {
  try {
    return shape.parse(
      JSON.parse(Buffer.from(cursor, 'base64url').toString('utf8')),
    );
  } catch {
    throw new AppError(400, 'This cursor is not valid', 'CURSOR_INVALID');
  }
};

/** Newest first, with a unique id to break ties. */
export const timeCursor = z.tuple([z.iso.datetime(), z.uuid()]);

/** Ask the database for `limit + 1` rows; the extra one tells if there is more. */
export const cutPage = <T>(
  rows: T[],
  limit: number,
  cursorOf: (row: T) => string,
) => {
  const page = rows.slice(0, limit);
  const last = page.at(-1);
  return {
    page,
    meta: { nextCursor: rows.length > limit && last ? cursorOf(last) : null },
  };
};

/** For `contains`: Prisma passes % and _ on as wildcards. */
export const likeText = (text: string) => text.replace(/[\\%_]/g, '\\$&');
