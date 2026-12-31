import {
  extendZodWithOpenApi,
  OpenAPIRegistry,
  OpenApiGeneratorV31,
} from '@asteasolutions/zod-to-openapi';
import { z } from 'zod';

extendZodWithOpenApi(z);

export const registry = new OpenAPIRegistry();

export const errorSchema = registry.register(
  'Error',
  z.object({
    error: z.object({
      code: z.string().openapi({ example: 'VALIDATION_ERROR' }),
      message: z.string(),
      details: z.unknown().optional(),
    }),
  }),
);

registry.registerComponent('securitySchemes', 'adminCookie', {
  type: 'apiKey',
  in: 'cookie',
  name: 'bs_admin',
});

export const json = <T extends z.ZodType>(schema: T, description = 'OK') => ({
  description,
  content: { 'application/json': { schema } },
});

export const errorResponse = (description: string) =>
  json(errorSchema, description);

registry.registerComponent('securitySchemes', 'userToken', {
  type: 'http',
  scheme: 'bearer',
  bearerFormat: 'JWT',
});

type Doc = {
  method: 'get' | 'post' | 'patch' | 'put' | 'delete';
  path: string;
  tag: string;
  summary: string;
  auth?: 'user' | 'admin';
  /** Needs X-Profile-Id. */
  actor?: boolean;
  body?: z.ZodType;
  query?: z.ZodObject;
  params?: z.ZodObject;
  /** Shape inside `data`. Leave out for 204. */
  data?: z.ZodType;
  meta?: z.ZodType;
  status?: number;
  errors?: Record<number, string>;
};

/** Describes one route. Express handles `:id` while OpenAPI writes `{id}`. */
export const document = (doc: Doc) => {
  const errors: Record<number, string> = {};
  if (doc.body || doc.query) errors[400] = 'Invalid input';
  if (doc.auth) errors[401] = 'Not logged in';
  if (doc.actor) errors[403] = 'PROFILE_NOT_OWNED';
  Object.assign(errors, doc.errors);
  registry.registerPath({
    method: doc.method,
    path: `/api/v1${doc.path.replace(/:(\w+)/g, '{$1}')}`,
    tags: [doc.tag],
    summary: doc.summary,
    ...(doc.auth && {
      security: [{ [doc.auth === 'user' ? 'userToken' : 'adminCookie']: [] }],
    }),
    request: {
      ...(doc.actor && { headers: z.object({ 'X-Profile-Id': z.uuid() }) }),
      ...(doc.query && { query: doc.query }),
      ...(doc.params && { params: doc.params }),
      ...(doc.body && {
        body: {
          required: true,
          content: { 'application/json': { schema: doc.body } },
        },
      }),
    },
    responses: {
      [doc.status ?? (doc.data ? 200 : 204)]: doc.data
        ? json(
            z.object({ data: doc.data, ...(doc.meta && { meta: doc.meta }) }),
          )
        : { description: 'Done' },
      ...Object.fromEntries(
        Object.entries(errors).map(([status, text]) => [
          status,
          errorResponse(text),
        ]),
      ),
    },
  });
};

export const cursorMeta = z.object({ nextCursor: z.string().nullable() });
export const pageMeta = z.object({
  page: z.number().int(),
  pageSize: z.number().int(),
  total: z.number().int(),
});

export const buildOpenApi = () =>
  new OpenApiGeneratorV31(registry.definitions).generateDocument({
    openapi: '3.1.0',
    info: { title: 'BarkSocial API', version: '1.0.0' },
    servers: [{ url: '/' }],
  });
