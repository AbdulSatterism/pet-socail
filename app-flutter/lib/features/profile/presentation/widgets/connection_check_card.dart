import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/socket_service.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/connection_check.dart';

/// Developer tool: proves that the API, worker and live connection work together.
class ConnectionCheckCard extends ConsumerWidget {
  const ConnectionCheckCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final connected = ref.watch(socketConnectedProvider).value ?? false;
    final check = ref.watch(connectionCheckProvider);

    final result = switch (check) {
      AsyncLoading() => null,
      AsyncError(error: TimeoutException()) => l10n.checkTimeout,
      AsyncError(:final error) => apiErrorText(l10n, error),
      AsyncData(value: final time?) => l10n.checkPassed(time.inMilliseconds),
      _ => null,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(l10n.checkTitle, style: text.titleMedium),
          Text(l10n.checkHint, style: text.bodySmall),
          Text(connected ? l10n.checkConnected : l10n.checkDisconnected),
          if (result != null)
            Semantics(
              liveRegion: true,
              child: Text(
                result,
                style: text.titleSmall?.copyWith(color: check.hasError ? AppColors.danger : null),
              ),
            ),
          AppButton(
            label: l10n.checkRun,
            loading: check.isLoading,
            onPressed: () => ref.read(connectionCheckProvider.notifier).run(),
          ),
        ],
      ),
    );
  }
}
