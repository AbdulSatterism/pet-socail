import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/widgets/log_out_button.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/router/routes.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Widget row(IconData icon, String label, VoidCallback onTap, {bool danger = false}) => ListTile(
      leading: Icon(icon, color: danger ? AppColors.danger : AppColors.textMuted),
      title: Text(label, style: TextStyle(color: danger ? AppColors.danger : null)),
      onTap: onTap,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
      ),
      body: ListView(
        children: [
          row(Iconsax.archive_tick_copy, l10n.saved_title, () => context.push(Routes.saved)),
          row(Iconsax.user_edit_copy, l10n.settingsOwner, () => context.push(Routes.editOwner)),
          row(Iconsax.lock_1_copy, l10n.settingsPrivacy, () => context.push(Routes.privacy)),
          row(Iconsax.notification_copy, l10n.settingsPush, () => context.push(Routes.push)),
          row(Iconsax.slash_copy, l10n.settingsBlocked, () => context.push(Routes.blocked)),
          row(Iconsax.mobile_copy, l10n.settingsSessions, () => context.push(Routes.sessions)),
          row(Iconsax.logout_copy, l10n.logOut, () => confirmLogOut(context, ref)),
          const Divider(color: AppColors.field),
          row(
            Iconsax.trash_copy,
            l10n.settingsDelete,
            () => context.push(Routes.deleteAccount),
            danger: true,
          ),
        ],
      ),
    );
  }
}
