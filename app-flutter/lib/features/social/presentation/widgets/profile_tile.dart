import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_skeleton.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../data/models.dart';
import 'profile_actions.dart';

/// A row with picture, name and owner. It opens the profile; the dots open the actions.
class ProfileTile extends ConsumerWidget {
  const ProfileTile({required this.profile, this.trailing, this.onOpen, super.key});

  final ProfileSummary profile;

  /// Shown in place of the dots.
  final Widget? trailing;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final subtitle = profile.isPage
        ? l10n.categoryName(profile.category ?? '')
        : switch (profile.ownerName) {
            final name? => l10n.petOwner(name),
            null => '@${profile.handle}',
          };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSizes.sidePadding),
      leading: ExcludeSemantics(
        child: AppAvatar(name: profile.name, imageUrl: Env.resolveOrNull(profile.avatarUrl)),
      ),
      title: Text(
        profile.name,
        style: text.titleSmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitle,
        style: text.bodySmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing:
          trailing ??
          (profile.relation.isOwn
              ? null
              : IconButton(
                  tooltip: l10n.moreActions,
                  onPressed: () => showProfileActions(context, profile.id),
                  icon: const Icon(Iconsax.more_copy, color: AppColors.textMuted),
                )),
      onTap: () {
        onOpen?.call();
        context.push(Routes.profileOf(profile.id));
      },
    );
  }
}

class ProfileTilesSkeleton extends StatelessWidget {
  const ProfileTilesSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    physics: const NeverScrollableScrollPhysics(),
    children: [
      for (var i = 0; i < 8; i++)
        const ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: AppSizes.sidePadding),
          leading: AppSkeleton(width: 40, height: 40, radius: 20),
          title: Align(alignment: Alignment.centerLeft, child: AppSkeleton(width: 140)),
          subtitle: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(top: 6),
              child: AppSkeleton(width: 90, height: 12),
            ),
          ),
        ),
    ],
  );
}
