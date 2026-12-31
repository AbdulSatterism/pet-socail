import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../providers/session.dart';

/// Asks first, then logs out on this phone.
Future<void> confirmLogOut(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final session = ref.read(sessionProvider.notifier);
  if (await askFirst(context, title: l10n.logOutQuestion, action: l10n.logOut)) {
    await session.logOut();
  }
}
