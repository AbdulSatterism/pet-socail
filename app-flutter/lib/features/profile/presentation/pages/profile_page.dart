import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/presentation/widgets/app_shell.dart';
import '../../../core/router/routes.dart';
import '../../../social/presentation/widgets/profile_view.dart';
import '../../../social/presentation/widgets/switch_profile_sheet.dart';
import '../widgets/connection_check_card.dart';

/// The acting pet or page, as the owner sees it.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(meProvider)?.active;
    return TabScaffold(
      title: TextButton.icon(
        onPressed: () => showSwitchProfile(context, ref),
        iconAlignment: IconAlignment.end,
        icon: Icon(Iconsax.arrow_down_1_copy, size: 18, semanticLabel: l10n.switchProfile),
        label: Text(
          active?.name ?? '',
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).appBarTheme.titleTextStyle,
        ),
      ),
      actions: [
        IconButton(
          tooltip: l10n.requestsTitle,
          onPressed: () => context.push(Routes.requests),
          icon: const Icon(Iconsax.user_add_copy),
        ),
        IconButton(
          tooltip: l10n.settings,
          onPressed: () => context.push(Routes.settings),
          icon: const Icon(Iconsax.setting_2_copy),
        ),
      ],
      body: active == null
          ? const SizedBox.shrink()
          : ProfileView(
              key: ValueKey(active.id),
              id: active.id,
              footer: kDebugMode ? const ConnectionCheckCard() : null,
            ),
    );
  }
}
