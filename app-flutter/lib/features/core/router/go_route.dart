import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/data/models.dart';
import '../../auth/presentation/pages/code_page.dart';
import '../../auth/presentation/pages/email_page.dart';
import '../../auth/presentation/pages/login_page.dart';
import '../../auth/presentation/pages/owner_setup_page.dart';
import '../../auth/presentation/pages/password_page.dart';
import '../../auth/presentation/pages/pet_setup_page.dart';
import '../../auth/presentation/pages/restore_page.dart';
import '../../auth/presentation/pages/splash_page.dart';
import '../../auth/presentation/pages/start_page.dart';
import '../../auth/presentation/pages/welcome_page.dart';
import '../../auth/presentation/providers/session.dart';
import '../../chat/presentation/pages/chat_page.dart';
import '../../chat/presentation/pages/messages_page.dart';
import '../../events/presentation/pages/events_page.dart';
import '../../home/presentation/pages/home_page.dart';
import '../../notifications/presentation/pages/notifications_page.dart';
import '../../pethub/presentation/pages/pet_hub_page.dart';
import '../../posts/presentation/pages/composer_page.dart';
import '../../posts/presentation/pages/post_grid_page.dart';
import '../../posts/presentation/pages/post_page.dart';
import '../../posts/presentation/providers/posts.dart';
import '../../profile/presentation/pages/profile_page.dart';
import '../../reels/presentation/pages/reel_composer_page.dart';
import '../../reels/presentation/pages/reel_viewer_page.dart';
import '../../reels/presentation/pages/reels_page.dart';
import '../../settings/presentation/pages/blocked_page.dart';
import '../../settings/presentation/pages/delete_account_page.dart';
import '../../settings/presentation/pages/privacy_page.dart';
import '../../settings/presentation/pages/push_page.dart';
import '../../settings/presentation/pages/sessions_page.dart';
import '../../settings/presentation/pages/settings_page.dart';
import '../../social/presentation/pages/other_profile_page.dart';
import '../../social/presentation/pages/profile_form_page.dart';
import '../../social/presentation/pages/requests_page.dart';
import '../../social/presentation/pages/search_page.dart';
import '../../social/presentation/pages/ties_page.dart';
import '../../stories/presentation/pages/story_composer_page.dart';
import '../presentation/widgets/app_shell.dart';
import 'routes.dart';

part 'go_route.g.dart';

/// Where [path] must go instead, or null when it may open.
@visibleForTesting
String? redirectFor(AsyncValue<SessionState> session, String path) {
  if (session.hasError || !session.hasValue) return path == Routes.splash ? null : Routes.splash;

  final inAuth = path.startsWith(Routes.start);
  final inSetup = path == Routes.ownerSetup || path == Routes.petSetup;
  switch (session.requireValue) {
    case SignedIn(:final me):
      if (me.deleteAfter != null) return path == Routes.restore ? null : Routes.restore;
      return switch (me.nextStep) {
        SetupStep.owner => path == Routes.ownerSetup ? null : Routes.ownerSetup,
        // Going back to the first setup page is fine.
        SetupStep.pet => inSetup ? null : Routes.petSetup,
        SetupStep.done =>
          inAuth ||
                  inSetup ||
                  {Routes.splash, Routes.welcome, Routes.restore}.contains(path)
              ? Routes.home
              : null,
      };
    case SignedOut(welcomed: false):
      return path == Routes.welcome ? null : Routes.welcome;
    case SignedOut(:final draft):
      if (!inAuth) {
        // Continue an unfinished sign-up or reset.
        if (draft == null) return Routes.start;
        return draft.token == null ? Routes.code : Routes.password;
      }
      if (path == Routes.code && draft == null) return Routes.start;
      if (path == Routes.password && draft?.token == null) return Routes.start;
      return null;
  }
}

/// The parts of the session that [redirectFor] reads. A refresh runs only when one of them
/// changes: refreshing after an edit could bring back the page that is just closing.
Object? _redirectInputs(AsyncValue<SessionState> session) => (
  session.hasError,
  switch (session.value) {
    SignedIn(:final me) => (me.nextStep, me.deleteAfter != null),
    SignedOut(:final welcomed, :final draft) => (welcomed, draft != null, draft?.token != null),
    null => null,
  },
);

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  final changes = ValueNotifier(0);
  ref
    ..listen(sessionProvider.select(_redirectInputs), (_, _) => changes.value++)
    ..onDispose(changes.dispose);
  AsyncValue<SessionState> session() => ref.read(sessionProvider);
  // Redirects run first, so these pages always find what they need. During the change
  // to another page the old one may build once more; it then shows the splash page.
  AuthDraft? draft() => switch (session().value) {
    SignedOut(:final draft) => draft,
    _ => null,
  };

  OwnProfile? own(String? id) => switch (session().value) {
    SignedIn(:final me) => me.profiles.where((p) => p.id == id).firstOrNull,
    _ => null,
  };

  StatefulShellBranch tab(String path, GoRouterWidgetBuilder builder) =>
      StatefulShellBranch(routes: [GoRoute(path: path, builder: builder)]);

  String? waiting;
  final router = GoRouter(
    refreshListenable: changes,
    redirect: (_, state) {
      final path = state.uri.path;
      final target = redirectFor(session(), path);
      // A shared link that arrives before the session is read opens afterwards.
      if (target == Routes.splash && path.startsWith('/post/')) waiting = path;
      if (target != Routes.home || waiting == null) return target;
      final link = waiting;
      waiting = null;
      return link;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomePage()),
      GoRoute(
        path: Routes.start,
        builder: (_, _) => const StartPage(),
        routes: [
          GoRoute(
            path: 'login',
            builder: (_, state) =>
                LoginPage(passwordChanged: state.uri.queryParameters.containsKey('changed')),
          ),
          GoRoute(
            path: 'email',
            builder: (_, state) => EmailPage(
              flow: state.uri.queryParameters['flow'] == CodeFlow.reset.name
                  ? CodeFlow.reset
                  : CodeFlow.signUp,
            ),
          ),
          GoRoute(
            path: 'code',
            builder: (_, _) => switch (draft()) {
              final draft? => CodePage(draft: draft),
              null => const SplashPage(),
            },
          ),
          GoRoute(
            path: 'password',
            builder: (_, _) => switch (draft()) {
              final draft? => PasswordPage(flow: draft.flow),
              null => const SplashPage(),
            },
          ),
        ],
      ),
      GoRoute(
        path: Routes.ownerSetup,
        builder: (_, _) => switch (session().value) {
          SignedIn(:final me) => OwnerSetupPage(me: me),
          _ => const SplashPage(),
        },
        routes: [GoRoute(path: 'pet', builder: (_, _) => const PetSetupPage())],
      ),
      GoRoute(path: Routes.restore, builder: (_, _) => const RestorePage()),
      GoRoute(
        path: Routes.messages,
        builder: (_, _) => const MessagesPage(),
        routes: [GoRoute(path: 'requests', builder: (_, _) => const MessageRequestsPage())],
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (_, state) => ChatPage(otherId: state.pathParameters['id']!),
      ),
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsPage()),
      GoRoute(path: Routes.newPost, builder: (_, _) => const ComposerPage()),
      GoRoute(path: Routes.newStory, builder: (_, _) => const StoryComposerPage()),
      GoRoute(path: Routes.newReel, builder: (_, _) => const ReelComposerPage()),
      GoRoute(
        path: Routes.reelView,
        builder: (_, state) => switch (state.extra) {
          final ReelViewerArgs args => ReelViewerPage(
            path: args.path,
            initialIndex: args.initialIndex,
          ),
          _ => const SplashPage(),
        },
      ),
      GoRoute(
        path: Routes.saved,
        builder: (context, _) {
          final l10n = AppLocalizations.of(context);
          return PostGridPage(
            title: l10n.saved_title,
            path: '/saved',
            emptyBody: l10n.savedEmptyBody,
          );
        },
      ),
      GoRoute(
        path: '/tag/:tag',
        builder: (_, state) {
          final tag = state.pathParameters['tag']!;
          return PostGridPage(
            title: '#$tag',
            path: '/hashtags/${Uri.encodeComponent(tag)}/posts',
          );
        },
      ),
      GoRoute(
        path: '/post/:id',
        builder: (_, state) => PostPage(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) =>
                switch (ref.read(postStoreProvider)[state.pathParameters['id']]) {
                  final post? => ComposerPage(post: post),
                  null => PostPage(id: state.pathParameters['id']!),
                },
          ),
        ],
      ),
      GoRoute(path: Routes.search, builder: (_, _) => const SearchPage()),
      GoRoute(path: Routes.requests, builder: (_, _) => const RequestsPage()),
      GoRoute(
        path: Routes.newPet,
        builder: (_, _) => const ProfileFormPage.create(isPage: false),
      ),
      GoRoute(
        path: Routes.newPage,
        builder: (_, _) => const ProfileFormPage.create(isPage: true),
      ),
      GoRoute(
        path: '/p/:id',
        builder: (_, state) => OtherProfilePage(id: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: ':list',
            redirect: (_, state) => TiesPage.lists.contains(state.pathParameters['list'])
                ? null
                : Routes.profileOf(state.pathParameters['id']!),
            builder: (_, state) => TiesPage(
              id: state.pathParameters['id']!,
              list: state.pathParameters['list']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/edit/:id',
        builder: (_, state) => switch (own(state.pathParameters['id'])) {
          final profile? => ProfileFormPage.edit(profile),
          null => const SplashPage(),
        },
      ),
      GoRoute(
        path: Routes.settings,
        builder: (_, _) => const SettingsPage(),
        routes: [
          GoRoute(
            path: 'owner',
            builder: (_, _) => switch (session().value) {
              SignedIn(:final me) => OwnerSetupPage(me: me, editing: true),
              _ => const SplashPage(),
            },
          ),
          GoRoute(path: 'privacy', builder: (_, _) => const PrivacyPage()),
          GoRoute(path: 'push', builder: (_, _) => const PushPage()),
          GoRoute(path: 'blocked', builder: (_, _) => const BlockedPage()),
          GoRoute(path: 'sessions', builder: (_, _) => const SessionsPage()),
          GoRoute(path: 'delete', builder: (_, _) => const DeleteAccountPage()),
        ],
      ),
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
