import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/router/routes.dart';

/// Own pets and pages. The chosen one acts from now on.
Future<void> showSwitchProfile(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final me = ref.read(meProvider);
  if (me == null) return;
  final chosen = await showAppSheet<OwnProfile>(
    context,
    title: l10n.switchProfile,
    builder: (sheet) => Column(
      children: [
        for (final profile in me.profiles)
          ListTile(
            contentPadding: EdgeInsets.zero,
            selected: profile.id == me.active?.id,
            selectedColor: AppColors.heading,
            leading: ExcludeSemantics(
              child: AppAvatar(
                name: profile.name,
                imageUrl: Env.resolveOrNull(profile.avatarUrl),
              ),
            ),
            title: Text(profile.name),
            subtitle: Text(
              profile.isPage ? l10n.categoryName(profile.category ?? '') : '@${profile.handle}',
            ),
            trailing: profile.id == me.active?.id
                ? const Icon(Iconsax.tick_circle, color: AppColors.primary)
                : null,
            onTap: () => Navigator.of(sheet).pop(profile),
          ),
        const Divider(color: AppColors.field),
        for (final (icon, label, route) in [
          (Iconsax.add_circle_copy, l10n.addPet, Routes.newPet),
          (Iconsax.shop_add_copy, l10n.createPage, Routes.newPage),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: AppColors.primary),
            title: Text(label),
            onTap: () {
              Navigator.of(sheet).pop();
              context.push(route);
            },
          ),
      ],
    ),
  );
  if (chosen == null || chosen.id == me.active?.id || !context.mounted) return;
  final session = ref.read(sessionProvider.notifier);
  if (await runAction(context, () => session.switchTo(chosen.id)) && context.mounted) {
    showNotice(context, l10n.actingAs(chosen.name));
  }
}
