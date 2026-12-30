import pino from 'pino';
import config from '../config';

const pretty = config.node_env === 'development';

export const logger = pino({
  level: config.log_level,
  // Tokens, codes and passwords must never reach the logs.
  redact: {
    paths: [
      'req.headers.authorization',
      'req.headers.cookie',
      'res.headers["set-cookie"]',
      '*.password',
      '*.passwordHash',
      '*.token',
      '*.code',
    ],
    censor: '[redacted]',
  },
  ...(pretty && {
    transport: {
      target: 'pino-pretty',
      options: { translateTime: 'HH:MM:ss', ignore: 'pid,hostname' },
    },
  }),
});

/** Kept for existing callers; both names write to the same logger. */
export const errorLogger = logger;
