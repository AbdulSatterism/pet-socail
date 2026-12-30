import 'package:material_ui/material_ui.dart';

import '../../data/constants/color_constants.dart';

enum AppButtonKind { primary, secondary, danger }

/// The pill button used everywhere. While [loading] it shows a spinner and ignores taps.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (kind) {
      AppButtonKind.primary => (AppColors.primary, Colors.white),
      AppButtonKind.secondary => (AppColors.buttonSecondary, AppColors.text),
      AppButtonKind.danger => (AppColors.danger, Colors.white),
    };

    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background.withValues(alpha: 0.5),
        disabledForegroundColor: foreground,
        minimumSize: const Size.fromHeight(48),
        shape: const StadiumBorder(),
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      child: loading
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
                semanticsLabel: label,
              ),
            )
          : Text(label, textAlign: TextAlign.center),
    );
  }
}
