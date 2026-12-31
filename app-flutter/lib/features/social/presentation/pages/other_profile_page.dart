import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../providers/social.dart';
import '../widgets/profile_actions.dart';
import '../widgets/profile_view.dart';

class OtherProfilePage extends ConsumerWidget {
  const OtherProfilePage({required this.id, super.key});

  /// Id, or the handle when it comes from a mention.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileDetailProvider(id)).value;
    void leave() {
      if (context.mounted && context.canPop()) context.pop();
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
        title: Text(profile?.isPage ?? false ? l10n.pageProfile : l10n.petProfile),
        actions: [
          if (profile != null && !profile.relation.isOwn)
            IconButton(
              tooltip: l10n.moreActions,
              icon: const Icon(Iconsax.more_circle_copy),
              onPressed: () async {
                if (await showProfileActions(context, profile.id)) leave();
              },
            ),
        ],
      ),
      // The lists of a profile need its real id.
      body: ProfileView(id: profile?.id ?? id, onGone: leave),
    );
  }
}
