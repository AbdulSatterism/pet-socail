import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_logo.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../providers/session.dart';

/// Shown while the saved session is read, or when that failed.
class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session.hasError && !session.isLoading) {
      return Scaffold(
        body: ErrorView(
          error: session.error!,
          onRetry: () => ref.invalidate(sessionProvider),
        ),
      );
    }
    return const Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.2, 0.75],
            colors: [AppColors.surface, AppColors.primary],
          ),
        ),
        child: Center(child: AppLogo(size: 160, inverted: true)),
      ),
    );
  }
}
