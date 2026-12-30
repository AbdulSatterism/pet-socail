import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../providers/session.dart';

/// Asks first, then logs out on this phone.
Future<void> confirmLogOut(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final session = ref.read(sessionProvider.notifier);
  final yes = await showAppSheet<bool>(
    context,
    title: l10n.logOutQuestion,
    builder: (context) => Column(
      spacing: 12,
      children: [
        AppButton(
          label: l10n.logOut,
          kind: AppButtonKind.danger,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        AppButton(
          label: l10n.cancel,
          kind: AppButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
  );
  if (yes ?? false) await session.logOut();
}
