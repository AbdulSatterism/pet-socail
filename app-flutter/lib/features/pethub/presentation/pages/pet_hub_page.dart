import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_shell.dart';
import '../../../core/presentation/widgets/state_views.dart';

class PetHubPage extends StatelessWidget {
  const PetHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabScaffold(
      body: EmptyView(
        icon: Iconsax.pet,
        title: l10n.petHubEmptyTitle,
        body: l10n.petHubEmptyBody,
      ),
    );
  }
}
