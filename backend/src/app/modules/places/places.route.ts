import express from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import { prisma } from '@/util/db';

const place = z.object({ id: z.number().int(), name: z.string() });
document({
  method: 'get',
  path: '/places/cities',
  tag: 'Places',
  summary: 'Cities with their areas',
  data: z.array(place.extend({ areas: z.array(place) })),
});

const router = express.Router();
router.get('/cities', async (_req, res) => {
  const select = { id: true, name: true } as const;
  const cities = await prisma.city.findMany({
    select: { ...select, areas: { select, orderBy: { name: 'asc' } } },
    orderBy: { name: 'asc' },
  });
  respond(res, cities);
});

export const PlacesRoutes = router;
