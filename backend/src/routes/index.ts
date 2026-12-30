import express from 'express';
import config from '@/config';
import { AdminRoutes } from '../app/modules/admin/admin.route';
import { DevRoutes } from '../app/modules/system/system.route';

const router = express.Router();

// The starter's /auth and /user routes are not mounted. They return password hashes
// and use the old user table; Phase 1 rebuilds them on the new data model.
router.use('/admin', AdminRoutes);
if (!config.is_production) router.use('/dev', DevRoutes);

export default router;
