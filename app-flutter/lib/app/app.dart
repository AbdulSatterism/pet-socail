import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/providers/session.dart';
import '../features/chat/presentation/providers/outbox.dart';
import '../features/core/router/go_route.dart';
import '../features/core/router/routes.dart';
import '../features/core/services/socket_service.dart';
import '../features/core/theme/app_theme.dart';
import '../features/notifications/presentation/providers/notifications.dart';
import '../features/notifications/presentation/providers/push.dart';
import '../features/posts/presentation/providers/publisher.dart';
import '../l10n/app_localizations.dart';

class BarkSocialApp extends ConsumerStatefulWidget {
  const BarkSocialApp({super.key});

  @override
  ConsumerState<BarkSocialApp> createState() => _BarkSocialAppState();
}

class _BarkSocialAppState extends ConsumerState<BarkSocialApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // The server sends a push only to a user without a live connection.
      onPause: () {
        if (ref.read(meProvider) != null) ref.read(socketServiceProvider).pause();
      },
      onResume: () {
        if (ref.read(meProvider) != null) ref.read(socketServiceProvider).connect();
        ref.read(sessionProvider.notifier).refresh();
        ref.read(publisherProvider.notifier).retryLost();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// A new message while the app is open. No push is sent then.
  void _showBanner(SocketEvent? event) {
    if (event == null || event.name != 'message:new') return;
    final banner = event.data['banner'];
    final sender = (event.data['message'] as Map?)?['senderId'];
    if (banner is! Map || sender is! String) return;
    final route = Routes.chat(sender);
    // The open chat shows it already.
    if (ref.read(routerProvider).state.uri.path == route) return;
    final open = ref.read(openTargetProvider);
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            '${banner['title']}: ${banner['body']}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: AppLocalizations.of(_messenger.currentContext!).open,
            onPressed: () => open((
              type: 'MESSAGE',
              profileId: event.data['profileId'] as String?,
              entityType: 'CHAT',
              entityId: sender,
            )),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // Uploads go on whatever page is open.
    ref.listen(publisherProvider, (_, _) {});
    // The live connection exists exactly as long as a login.
    final signedIn = ref.watch(sessionProvider.select((s) => s.value is SignedIn));
    if (signedIn) {
      ref
        ..listen(outboxProvider, (_, _) {})
        ..listen(pushRegistrationProvider, (_, _) {});
      ref.listen(socketEventsProvider, (_, event) => _showBanner(event.value));
      ref.listen(socketKickedProvider, (_, _) => ref.read(sessionProvider.notifier).refresh());
    }

    return MaterialApp.router(
      scaffoldMessengerKey: _messenger,
      title: 'BarkSocial',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: ref.watch(routerProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
    );
  }
}
