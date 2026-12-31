import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../social/presentation/providers/social.dart';
import '../../../social/presentation/widgets/profile_tile.dart';

class BlockedPage extends ConsumerWidget {
  const BlockedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final blocked = ref.watch(blockedOwnersProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsBlocked),
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
      ),
      body: switch (blocked) {
        AsyncValue(value: final owners?) when owners.isEmpty => EmptyView(
          icon: Iconsax.slash,
          title: l10n.blockedEmptyTitle,
          body: l10n.blockedEmptyBody,
        ),
        AsyncValue(value: final owners?) => ListView(
          children: [
            for (final owner in owners)
              ListTile(
                title: Text(owner.ownerName ?? l10n.unnamedOwner),
                subtitle: Text(owner.profileNames.join(', ')),
                trailing: TextButton(
                  onPressed: () => runAction(
                    context,
                    () => ref.read(blockedOwnersProvider.notifier).unblock(owner.userId),
                  ),
                  child: Text(l10n.unblock),
                ),
              ),
          ],
        ),
        AsyncValue(:final error?, isLoading: false) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(blockedOwnersProvider),
        ),
        _ => const ProfileTilesSkeleton(),
      },
    );
  }
}
