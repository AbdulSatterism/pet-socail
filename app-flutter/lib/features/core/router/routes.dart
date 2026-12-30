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

  static const home = '/home';
  static const events = '/events';
  static const petHub = '/pet-hub';
  static const reels = '/reels';
  static const profile = '/profile';
}
