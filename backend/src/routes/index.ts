import express from 'express';
import config from '@/config';
import { AdminRoutes } from '../app/modules/admin/admin.route';
import { AuthRoutes } from '../app/modules/auth/auth.route';
import { MediaRoutes } from '../app/modules/media/media.route';
import {
  ConversationRoutes,
  MessageRoutes,
} from '../app/modules/chat/chat.route';
import { NotificationRoutes } from '../app/modules/notifications/notifications.route';
import { CommentRoutes } from '../app/modules/comments/comments.route';
import {
  PostRoutes,
  postLists,
  ReelRoutes,
} from '../app/modules/posts/posts.route';
import {
  profileStories,
  StoryRoutes,
} from '../app/modules/stories/stories.route';
import { PlacesRoutes } from '../app/modules/places/places.route';
import {
  ProfileRoutes,
  RequestRoutes,
} from '../app/modules/profiles/profiles.route';
import { ReportRoutes } from '../app/modules/reports/reports.route';
import { SearchRoutes } from '../app/modules/search/search.route';
import { BlockRoutes } from '../app/modules/social/blocks.route';
import { DevRoutes } from '../app/modules/system/system.route';
import { MeRoutes } from '../app/modules/users/me.route';

const router = express.Router();

router.use('/auth', AuthRoutes);
router.use('/me', MeRoutes);
router.use('/media', MediaRoutes);
router.use('/places', PlacesRoutes);
router.use(postLists);
router.use(profileStories);
router.use(NotificationRoutes);
router.use('/conversations', ConversationRoutes);
router.use('/messages', MessageRoutes);
router.use('/posts', PostRoutes);
router.use('/reels', ReelRoutes);
router.use('/comments', CommentRoutes);
router.use('/stories', StoryRoutes);
router.use('/profiles', ProfileRoutes);
router.use('/requests', RequestRoutes);
router.use('/search', SearchRoutes);
router.use('/reports', ReportRoutes);
router.use('/blocks', BlockRoutes);
router.use('/admin', AdminRoutes);
if (!config.is_production) router.use('/dev', DevRoutes);

export default router;
