import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../services/api_exception.dart';

void showNotice(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Runs a small action, such as a follow, and shows a failure at the bottom of the page.
/// Returns true when it worked.
Future<bool> runAction(BuildContext context, Future<void> Function() action) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  try {
    await action();
    return true;
  } on Exception catch (error) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(apiErrorText(l10n, error))));
    return false;
  }
}
