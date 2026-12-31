import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/providers/session.dart';
import '../features/chat/presentation/providers/outbox.dart';
import '../features/core/router/go_route.dart';
import '../features/core/services/socket_service.dart';
import '../features/core/theme/app_theme.dart';
import '../features/notifications/presentation/providers/push.dart';
import '../features/posts/presentation/providers/publisher.dart';
import '../l10n/app_localizations.dart';

class BarkSocialApp extends ConsumerStatefulWidget {
  const BarkSocialApp({super.key});

  @override
  ConsumerState<BarkSocialApp> createState() => _BarkSocialAppState();
}

class _BarkSocialAppState extends ConsumerState<BarkSocialApp> {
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
      ref.listen(socketKickedProvider, (_, _) => ref.read(sessionProvider.notifier).refresh());
    }

    return MaterialApp.router(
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
