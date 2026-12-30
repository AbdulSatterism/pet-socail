import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/constants/color_constants.dart';
import '../../services/api_exception.dart';
import 'app_button.dart';

/// Shown when a list has nothing in it.
class EmptyView extends StatelessWidget {
  const EmptyView({required this.icon, required this.title, required this.body, super.key});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => _StateView(icon: icon, title: title, body: body);
}

/// Shown when loading failed, with a way to try again.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.error, required this.onRetry, super.key});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _StateView(
      icon: Iconsax.danger_copy,
      title: apiErrorText(l10n, error),
      action: AppButton(
        label: l10n.retry,
        kind: AppButtonKind.secondary,
        onPressed: onRetry,
      ),
    );
  }
}

class _StateView extends StatelessWidget {
  const _StateView({required this.icon, required this.title, this.body, this.action});

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppColors.primary100,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
              Text(title, style: text.titleMedium, textAlign: TextAlign.center),
              if (body case final body?)
                Text(
                  body,
                  style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}
