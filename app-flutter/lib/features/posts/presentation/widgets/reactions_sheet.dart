import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../social/data/models.dart';
import '../../../social/presentation/providers/social.dart';
import '../../../social/presentation/widgets/profile_list_view.dart';
import '../../data/models.dart';

/// Who gave a paw, with a button to follow them.
Future<void> showReactions(BuildContext context, Post post) {
  final l10n = AppLocalizations.of(context);
  return showTallSheet<void>(
    context,
    title: l10n.reactions,
    builder: (_) => ProfileListView(
      path: '/posts/${post.id}/paws',
      emptyTitle: l10n.reactionsEmpty,
      header: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 4,
          children: [
            const Icon(Iconsax.pet_copy, size: 18),
            Text(l10n.pawCount(post.reactionCount)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(l10n.likedBy, style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
      trailing: (profile) => FollowButton(profile: profile),
    ),
  );
}

/// A small follow button for a row. It keeps its own state after the tap.
class FollowButton extends ConsumerStatefulWidget {
  const FollowButton({required this.profile, super.key});

  final ProfileSummary profile;

  @override
  ConsumerState<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends ConsumerState<FollowButton> {
  bool _asked = false;

  Future<void> _follow() async {
    setState(() => _asked = true);
    final detail = ref.read(profileDetailProvider(widget.profile.id).notifier);
    final worked = await runAction(context, () => detail.setFollow(follow: true));
    if (!worked && mounted) setState(() => _asked = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final relation = widget.profile.relation;
    if (relation.isOwn) return const SizedBox.shrink();
    if (_asked || relation.follow != FollowState.none) {
      return Text(
        relation.follow == FollowState.requested ? l10n.requested : l10n.followingButton,
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return FilledButton(
      style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
      onPressed: _follow,
      child: Text(l10n.follow),
    );
  }
}
