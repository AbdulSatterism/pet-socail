import { randomUUID } from 'node:crypto';
import { pinoHttp } from 'pino-http';
import { logger } from './logger';

/** Logs one line per request with an id that is also sent back to the client. */
export const requestLogger = pinoHttp({
  logger,
  genReqId: (req, res) => {
    const given = req.headers['x-request-id'];
    const id =
      typeof given === 'string' && /^[\w-]{1,64}$/.test(given) ? given : randomUUID();
    res.setHeader('X-Request-Id', id);
    return id;
  },
  autoLogging: { ignore: req => req.url === '/health' || req.url === '/ready' },
  customLogLevel: (_req, res, err) =>
    err || res.statusCode >= 500 ? 'error' : res.statusCode >= 400 ? 'warn' : 'info',
  serializers: {
    // Path without the query string, which may hold personal data
    req: req => ({ id: req.id, method: req.method, path: String(req.url).split('?')[0] }),
    res: res => ({ status: res.statusCode }),
  },
});
