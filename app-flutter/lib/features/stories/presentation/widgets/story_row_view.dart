import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/router/routes.dart';
import '../pages/story_viewer.dart';
import '../providers/stories.dart';
import 'story_ring.dart';

/// "Your story" and the running stories of follows and friends.
class StoryRowView extends ConsumerWidget {
  const StoryRowView({super.key});

  static const _size = 68.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(meProvider)?.active;
    // A failure here must not cover the feed; pulling down tries again.
    final groups = ref.watch(storyRowProvider).value ?? const [];
    if (me == null) return const SizedBox.shrink();
    final own = groups.where((g) => g.author.id == me.id).firstOrNull;
    final others = [...groups.where((g) => g.author.id != me.id)];

    Widget entry(String label, String name, Widget picture, VoidCallback onTap) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: _size + 8,
          child: Column(
            spacing: 4,
            children: [
              picture,
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Stack(
            children: [
              entry(
                own == null ? l10n.storyAdd : l10n.storyYours,
                l10n.storyYours,
                own == null
                    ? AppAvatar(name: me.name, imageUrl: me.avatarUrl, size: _size)
                    : StoryRing(
                        name: me.name,
                        imageUrl: me.avatarUrl,
                        size: _size,
                        isNew: true,
                      ),
                own == null
                    ? () => context.push(Routes.newStory)
                    : () => openStories(context, [own], 0),
              ),
              Positioned(
                right: 0,
                top: _size - 32,
                // Small on purpose: the rest of the picture opens the story.
                child: Semantics(
                  button: true,
                  label: l10n.storyAdd,
                  excludeSemantics: true,
                  onTap: () => context.push(Routes.newStory),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.push(Routes.newStory),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Icon(Iconsax.add_circle, color: AppColors.primary, size: 24),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final (i, group) in others.indexed)
            entry(
              l10n.storyOf(group.author.name),
              group.author.name,
              StoryRing(
                name: group.author.name,
                imageUrl: group.author.avatarUrl,
                size: _size,
                isNew: !group.allSeen,
              ),
              () => openStories(context, others, i),
            ),
        ],
      ),
    );
  }
}
