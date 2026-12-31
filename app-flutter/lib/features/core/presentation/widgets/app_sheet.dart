import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import 'app_button.dart';

/// Opens a sheet almost as tall as the page, for lists that scroll themselves.
Future<T?> showTallSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: FractionallySizedBox(
      heightFactor: 0.94,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            Expanded(child: builder(context)),
          ],
        ),
      ),
    ),
  ),
);

/// Asks before something is lost. Returns true for [action].
Future<bool> askFirst(
  BuildContext context, {
  required String title,
  required String action,
  String? cancel,
}) async {
  final yes = await showAppSheet<bool>(
    context,
    title: title,
    builder: (context) => Column(
      spacing: 12,
      children: [
        AppButton(
          label: action,
          kind: AppButtonKind.danger,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        AppButton(
          label: cancel ?? AppLocalizations.of(context).cancel,
          kind: AppButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// Opens a rounded bottom sheet that scrolls and stays above the keyboard.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true, // covers the tab bar
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              builder(context),
            ],
          ),
        ),
      ),
    ),
  );
}
