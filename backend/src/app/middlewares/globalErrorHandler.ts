import type { ErrorRequestHandler } from 'express';
import { ZodError } from 'zod';
import { Prisma } from '@/util/db';
import { logger } from '../../shared/logger';
import AppError, { defaultCode } from '../errors/AppError';

type HttpError = Error & { status?: number; expose?: boolean };

/** Null for an error that nobody planned. */
export const toAppError = (err: unknown): AppError | null => {
  if (err instanceof AppError) return err;

  if (err instanceof ZodError) {
    return new AppError(
      400,
      'Some fields are not valid',
      'VALIDATION_ERROR',
      err.issues.map(i => ({ path: i.path.join('.'), message: i.message })),
    );
  }

  if (err instanceof Prisma.PrismaClientKnownRequestError) {
    if (err.code === 'P2002') return new AppError(409, 'This already exists');
    if (err.code === 'P2025') return new AppError(404, 'Not found');
    return null;
  }

  // Errors from Express itself: broken JSON, body too large
  const http = err as HttpError;
  if (http?.expose && http.status && http.status < 500) {
    return new AppError(
      http.status,
      'The request could not be read',
      defaultCode(http.status),
    );
  }
  return null;
};

const globalErrorHandler: ErrorRequestHandler = (err, req, res, next) => {
  if (res.headersSent) return next(err);

  const known = toAppError(err);
  if (!known || known.statusCode >= 500) {
    (req.log ?? logger).error({ err }, 'request failed');
  }

  // Unknown errors stay in the log. The client never sees their text or stack.
  const { statusCode, code, message, details } =
    known ?? new AppError(500, 'Something went wrong');
  const wait = (details as { retryAfterSeconds?: number } | undefined)
    ?.retryAfterSeconds;
  if (statusCode === 429 && wait) res.setHeader('Retry-After', String(wait));
  res.status(statusCode).json({
    error: { code, message, ...(details !== undefined && { details }) },
  });
};

export default globalErrorHandler;
