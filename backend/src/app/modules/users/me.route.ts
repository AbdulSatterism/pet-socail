import express from 'express';
import { z } from 'zod';
import { document } from '@/openapi/registry';
import { respond } from '@/shared/respond';
import {
  MessagePolicy,
  PageCategory,
  PetGender,
  ProfileKind,
  Species,
} from '@/util/db';
import requireUser, { currentAuth } from '../../middlewares/auth';
import rateLimit from '../../middlewares/rateLimit';
import { SessionService } from '../auth/session.service';
import { ProfilesService } from '../profiles/profiles.service';
import { DeletionService } from './deletion.service';
import { MeService } from './me.service';

/** Optional text: spaces are cut and an empty value counts as missing. */
const text = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .transform(v => v || undefined)
    .optional();

const ownerSchema = z.object({
  fullName: z.string().trim().min(2).max(80),
  cityId: z.number().int().positive(),
  areaId: z.number().int().positive().optional(),
  bio: text(300),
  avatarMediaId: z.uuid().optional(),
});
const petSchema = z.object({
  name: z.string().trim().min(1).max(50),
  species: z.enum(Species),
  breed: text(60),
  bio: text(300),
  gender: z.enum(PetGender).optional(),
  birthDate: z.iso
    .date()
    .refine(
      v => v <= new Date().toISOString().slice(0, 10) && v >= '1950-01-01',
      'is not possible',
    )
    .optional(),
  traits: z.array(z.string().trim().min(1).max(40)).max(8).optional(),
  avatarMediaId: z.uuid().optional(),
});

const pageSchema = z.object({
  name: petSchema.shape.name,
  pageCategory: z.enum(PageCategory),
  bio: text(300),
  avatarMediaId: z.uuid().optional(),
});
/** Null or an empty text removes the value; a missing field stays as it is. */
const clearable = (max: number) =>
  z
    .string()
    .trim()
    .max(max)
    .transform(v => v || null)
    .nullable()
    .optional();
const changesSchema = z.object({
  name: petSchema.shape.name.optional(),
  species: z.enum(Species).optional(),
  breed: clearable(60),
  bio: clearable(300),
  gender: z.enum(PetGender).nullable().optional(),
  birthDate: petSchema.shape.birthDate.nullable(),
  traits: petSchema.shape.traits,
  pageCategory: z.enum(PageCategory).optional(),
  isPrivate: z.boolean().optional(),
  messagePolicy: z.enum(MessagePolicy).optional(),
  avatarMediaId: z.uuid().optional(),
});
const activeSchema = z.object({ profileId: z.uuid() });
const deletionSchema = z.object({ password: z.string().max(128).optional() });

const place = z.object({ id: z.number().int(), name: z.string() });
const profileSchema = z.object({
  id: z.uuid(),
  kind: z.enum(ProfileKind),
  handle: z.string(),
  name: z.string(),
  avatarUrl: z.string().nullable(),
  bio: z.string().nullable(),
  species: z.enum(Species).nullable(),
  breed: z.string().nullable(),
  gender: z.enum(PetGender).nullable(),
  birthDate: z.string().nullable(),
  traits: z.array(z.string()),
  pageCategory: z.enum(PageCategory).nullable(),
  isPrimary: z.boolean(),
  isPrivate: z.boolean(),
  messagePolicy: z.enum(MessagePolicy),
  hidden: z.boolean(),
});
const meSchema = z.object({
  id: z.uuid(),
  email: z.email(),
  fullName: z.string().nullable(),
  avatarUrl: z.string().nullable(),
  bio: z.string().nullable(),
  city: place.nullable(),
  area: place.nullable(),
  activeProfileId: z.uuid().nullable(),
  profiles: z.array(profileSchema),
  hasPassword: z.boolean(),
  /** Set while the account waits for deletion. */
  deleteAfter: z.iso.datetime().nullable(),
  nextStep: z.enum(['OWNER_PROFILE', 'PET_PROFILE', 'DONE']),
});
export const sessionSchema = z.object({
  id: z.uuid(),
  userAgent: z.string().nullable(),
  ip: z.string().nullable(),
  lastUsedAt: z.iso.datetime(),
  current: z.boolean(),
});
const idParams = z.object({ id: z.uuid() });

const shared = { tag: 'Me', auth: 'user' as const };
document({
  ...shared,
  method: 'get',
  path: '/me',
  summary: 'The logged-in owner, their pets and the next setup step',
  data: meSchema,
});
document({
  ...shared,
  method: 'patch',
  path: '/me',
  summary: 'Save the owner profile',
  body: ownerSchema,
  data: meSchema,
});
document({
  ...shared,
  method: 'post',
  path: '/me/pets',
  summary: 'Add a pet. The first one is the primary pet',
  body: petSchema,
  data: profileSchema,
  status: 201,
  errors: { 409: 'MEDIA_NOT_READY or PET_LIMIT' },
});
document({
  ...shared,
  method: 'get',
  path: '/me/sessions',
  summary: 'Phones that are logged in',
  data: z.array(sessionSchema),
});
document({
  ...shared,
  method: 'delete',
  path: '/me/sessions/:id',
  summary: 'Log out one phone',
  params: idParams,
});

document({
  ...shared,
  method: 'post',
  path: '/me/pages',
  summary: 'Create a page for a shop, clinic or shelter',
  body: pageSchema,
  data: profileSchema,
  status: 201,
  errors: { 409: 'MEDIA_NOT_READY or PAGE_LIMIT' },
});
document({
  ...shared,
  method: 'patch',
  path: '/me/profiles/:id',
  summary: 'Edit an own pet or page',
  params: idParams,
  body: changesSchema,
  data: profileSchema,
  errors: { 403: 'PROFILE_NOT_OWNED' },
});
document({
  ...shared,
  method: 'put',
  path: '/me/active-profile',
  summary: 'Remember which profile acts, also on other phones',
  body: activeSchema,
  data: meSchema,
  errors: { 403: 'PROFILE_NOT_OWNED' },
});
document({
  ...shared,
  method: 'post',
  path: '/me/deletion',
  summary: 'Delete the account after 14 days and log out everywhere',
  body: deletionSchema,
  errors: { 400: 'PASSWORD_WRONG' },
});
document({
  ...shared,
  method: 'delete',
  path: '/me/deletion',
  summary: 'Keep the account after all',
  data: meSchema,
});

const router = express.Router();
router.use(requireUser);

router.get('/', async (_req, res) =>
  respond(res, await MeService.get(currentAuth(res).user.id)),
);
router.patch('/', async (req, res) => {
  const input = ownerSchema.parse(req.body);
  respond(res, await MeService.updateOwner(currentAuth(res).user.id, input));
});
router.post('/pets', async (req, res) => {
  const input = petSchema.parse(req.body);
  respond(
    res,
    await ProfilesService.createPet(currentAuth(res).user.id, input),
    { status: 201 },
  );
});
router.post('/pages', async (req, res) => {
  const input = pageSchema.parse(req.body);
  respond(
    res,
    await ProfilesService.createPage(currentAuth(res).user.id, input),
    { status: 201 },
  );
});
router.patch('/profiles/:id', async (req, res) => {
  const { id } = idParams.parse(req.params);
  const changes = changesSchema.parse(req.body);
  respond(
    res,
    await ProfilesService.update(currentAuth(res).user.id, id, changes),
  );
});
router.put('/active-profile', async (req, res) => {
  const { user } = currentAuth(res);
  await ProfilesService.activate(
    user.id,
    activeSchema.parse(req.body).profileId,
  );
  respond(res, await MeService.get(user.id));
});
router.post(
  '/deletion',
  rateLimit({
    name: 'deletion',
    limit: 10,
    windowSeconds: 15 * 60,
    key: (_req, res) => currentAuth(res).user.id,
  }),
  async (req, res) => {
    const { password } = deletionSchema.parse(req.body);
    await DeletionService.request(currentAuth(res).user, password);
    res.status(204).end();
  },
);
router.delete('/deletion', async (_req, res) => {
  const { user } = currentAuth(res);
  await DeletionService.cancel(user.id);
  respond(res, await MeService.get(user.id));
});
router.get('/sessions', async (_req, res) => {
  const { user, familyId } = currentAuth(res);
  respond(res, await SessionService.list(user.id, familyId));
});
router.delete('/sessions/:id', async (req, res) => {
  const { id } = idParams.parse(req.params);
  await SessionService.revokeOwn(currentAuth(res).user.id, id);
  res.status(204).end();
});

export const MeRoutes = router;
