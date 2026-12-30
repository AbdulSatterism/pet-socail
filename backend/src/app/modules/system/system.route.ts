import express from 'express';
import { z } from 'zod';
import { json, registry } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { SystemService } from './system.service';

const check = z.enum(['up', 'down']);
export const systemStatusSchema = registry.register(
  'SystemStatus',
  z.object({ database: check, redis: check, worker: check }),
);

registry.registerPath({
  method: 'get',
  path: '/health',
  summary: 'The process is alive',
  responses: { 200: json(z.object({ data: z.object({ status: z.literal('ok') }) })) },
});
registry.registerPath({
  method: 'get',
  path: '/ready',
  summary: 'Database and Redis answer, so the API can take traffic',
  responses: {
    200: json(z.object({ data: systemStatusSchema })),
    503: json(z.object({ data: systemStatusSchema }), 'Not ready'),
  },
});
registry.registerPath({
  method: 'post',
  path: '/api/v1/dev/ping',
  summary: 'Development only: job through the worker, answered by a "system:pong" socket event',
  responses: { 202: json(z.object({ data: z.object({ requestId: z.uuid() }) }), 'Queued') },
});

/** Mounted at the root for load balancers and uptime checks. */
export const HealthRoutes = express.Router();
HealthRoutes.get('/health', (_req, res) => respond(res, { status: 'ok' }));
HealthRoutes.get('/ready', async (_req, res) => {
  const status = await SystemService.status();
  // A stopped worker delays jobs but the API still works, so it does not count here.
  const ready = status.database === 'up' && status.redis === 'up';
  respond(res, status, { status: ready ? 200 : 503 });
});

/** Not mounted in production. */
export const DevRoutes = express.Router();
DevRoutes.post('/ping', async (_req, res) => {
  respond(res, await SystemService.ping(), { status: 202 });
});
