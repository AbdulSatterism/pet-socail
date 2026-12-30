import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_shell.dart';
import '../../../core/presentation/widgets/state_views.dart';

class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TabScaffold(
      body: EmptyView(
        icon: Iconsax.calendar_1,
        title: l10n.eventsEmptyTitle,
        body: l10n.eventsEmptyBody,
      ),
    );
  }
}
