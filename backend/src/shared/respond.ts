import type { Response } from 'express';

export type CursorMeta = { nextCursor: string | null };
export type PageMeta = { page: number; pageSize: number; total: number };

/** Success body for every route: { data, meta? } */
export const respond = <T>(
  res: Response,
  data: T,
  options: { status?: number; meta?: CursorMeta | PageMeta } = {},
) => {
  res
    .status(options.status ?? 200)
    .json(options.meta ? { data, meta: options.meta } : { data });
};
