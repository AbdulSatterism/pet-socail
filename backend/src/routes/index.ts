import express from 'express';
import config from '@/config';
import { AdminRoutes } from '../app/modules/admin/admin.route';
import { AuthRoutes } from '../app/modules/auth/auth.route';
import { MediaRoutes } from '../app/modules/media/media.route';
import { PlacesRoutes } from '../app/modules/places/places.route';
import { DevRoutes } from '../app/modules/system/system.route';
import { MeRoutes } from '../app/modules/users/me.route';

const router = express.Router();

router.use('/auth', AuthRoutes);
router.use('/me', MeRoutes);
router.use('/media', MediaRoutes);
router.use('/places', PlacesRoutes);
router.use('/admin', AdminRoutes);
if (!config.is_production) router.use('/dev', DevRoutes);

export default router;
