import '../../auth/data/models.dart';

/// Addresses of all pages. Nested ones give the back button its target.
abstract final class Routes {
  static const splash = '/';
  static const welcome = '/welcome';

  static const start = '/start';
  static const login = '/start/login';
  static const loginAfterReset = '/start/login?changed=1';
  static const emailPath = '/start/email';
  static const code = '/start/code';
  static const password = '/start/password';
  static String email(CodeFlow flow) => '$emailPath?flow=${flow.name}';

  static const ownerSetup = '/setup';
  static const petSetup = '/setup/pet';

  /// While the account waits for deletion.
  static const restore = '/restore';

  static const home = '/home';
  static const events = '/events';
  static const petHub = '/pet-hub';
  static const reels = '/reels';
  static const profile = '/profile';

  static const newPost = '/new/post';
  static const newStory = '/new/story';
  static const newReel = '/new/reel';
  static const reelView = '/reels/view';
  static const saved = '/saved';
  static String post(String id) => '/post/$id';
  static String editPost(String id) => '/post/$id/edit';
  static String tag(String tag) => '/tag/${Uri.encodeComponent(tag)}';

  static const messages = '/messages';
  static const messageRequests = '/messages/requests';
  static String chat(String profileId) => '/chat/$profileId';
  static const notifications = '/notifications';

  static const search = '/search';
  static const requests = '/requests';
  static const newPet = '/new/pet';
  static const newPage = '/new/page';
  static String profileOf(String id) => '/p/$id';
  static String listOf(String id, String list) => '/p/$id/$list';
  static String editProfile(String id) => '/edit/$id';

  static const settings = '/settings';
  static const editOwner = '/settings/owner';
  static const privacy = '/settings/privacy';
  static const push = '/settings/push';
  static const blocked = '/settings/blocked';
  static const sessions = '/settings/sessions';
  static const deleteAccount = '/settings/delete';
}
