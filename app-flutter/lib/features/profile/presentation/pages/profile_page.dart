import 'package:flutter/foundation.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_shell.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/connection_check_card.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabScaffold(
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.sidePadding),
        children: [
          EmptyView(
            icon: Iconsax.profile_circle,
            title: l10n.profileEmptyTitle,
            body: l10n.profileEmptyBody,
          ),
          if (kDebugMode) const ConnectionCheckCard(),
        ],
      ),
    );
  }
}
