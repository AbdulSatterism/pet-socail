import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../events/presentation/pages/events_page.dart';
import '../../home/presentation/pages/home_page.dart';
import '../../pethub/presentation/pages/pet_hub_page.dart';
import '../../profile/presentation/pages/profile_page.dart';
import '../../reels/presentation/pages/reels_page.dart';
import '../presentation/widgets/app_shell.dart';

part 'go_route.g.dart';

abstract final class Routes {
  static const home = '/home';
  static const events = '/events';
  static const petHub = '/pet-hub';
  static const reels = '/reels';
  static const profile = '/profile';
}

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  StatefulShellBranch tab(String path, GoRouterWidgetBuilder builder) =>
      StatefulShellBranch(routes: [GoRoute(path: path, builder: builder)]);

  final router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          tab(Routes.home, (_, _) => const HomePage()),
          tab(Routes.events, (_, _) => const EventsPage()),
          tab(Routes.petHub, (_, _) => const PetHubPage()),
          tab(Routes.reels, (_, _) => const ReelsPage()),
          tab(Routes.profile, (_, _) => const ProfilePage()),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
