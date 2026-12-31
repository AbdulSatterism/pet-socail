import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/time_ago.dart';
import '../../../core/router/routes.dart';
import '../../data/models.dart';
import '../providers/posts.dart';
import 'caption_text.dart';
import 'comments_view.dart';
import 'post_menu.dart';
import 'post_pictures.dart';
import 'reactions_sheet.dart';

/// One post in the feed or on its own page.
class PostCard extends ConsumerWidget {
  const PostCard({required this.id, this.isPage = false, super.key});

  final String id;

  /// On its own page the comments are below, and the whole text shows.
  final bool isPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = ref.watch(postProvider(id));
    // Deleted, or the acting profile has just changed.
    if (post == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final store = ref.read(postStoreProvider.notifier);
    void paw(bool on) => runAction(context, () => store.setPaw(id, on));

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Author(post: post),
          if (post.pictures.isEmpty && post.caption != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: CaptionText(post.caption!, expanded: isPage),
            ),
          if (post.pictures.isNotEmpty)
            PostPictures(pictures: post.pictures, onDoubleTap: () => paw(true)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                // Shrinks when large text and large numbers meet on a small phone.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: post.pawed ? l10n.pawUndo : l10n.paw,
                            onPressed: () => paw(!post.pawed),
                            icon: Icon(
                              post.pawed ? Iconsax.pet : Iconsax.pet_copy,
                              color: post.pawed ? AppColors.primary : AppColors.text,
                            ),
                          ),
                          _Count(
                            count: post.reactionCount,
                            label: l10n.pawCount(post.reactionCount),
                            onTap: () => showReactions(context, post),
                          ),
                          IconButton(
                            tooltip: l10n.comments,
                            onPressed: isPage ? null : () => showComments(context, id),
                            icon: const Icon(Iconsax.message_copy, color: AppColors.text),
                          ),
                          _Count(
                            count: post.commentCount,
                            label: l10n.commentCount(post.commentCount),
                            onTap: isPage ? null : () => showComments(context, id),
                          ),
                          if (post.shareUrl case final url?)
                            IconButton(
                              tooltip: l10n.share,
                              onPressed: () => SharePlus.instance.share(ShareParams(text: url)),
                              icon: const Icon(Iconsax.send_2_copy, color: AppColors.text),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: post.saved ? l10n.unsave_post : l10n.save_post,
                  onPressed: () => runAction(context, () => store.setSaved(id, !post.saved)),
                  icon: Icon(
                    post.saved ? Iconsax.archive_tick : Iconsax.archive_minus_copy,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
          if (post.pictures.isNotEmpty && post.caption != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CaptionText(post.caption!, expanded: isPage),
            ),
          if (post.edited)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.postEdited, style: text.bodySmall),
            ),
        ],
      ),
    );
  }
}

class _Author extends StatelessWidget {
  const _Author({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final author = post.author;
    final kind = author.isPage ? l10n.categoryName(author.category ?? '') : post.breed;
    final under = [
      if (!author.isPage)
        if (author.ownerName case final name?) l10n.petOwner(name),
      timeAgo(context, post.publishedAt),
    ].join(' • ');
    return InkWell(
      onTap: () => context.push(Routes.profileOf(author.id)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          spacing: 10,
          children: [
            ExcludeSemantics(
              child: AppAvatar(name: author.name, imageUrl: author.avatarUrl),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: author.name, style: text.titleSmall),
                        if (kind != null) TextSpan(text: '  • $kind', style: text.bodySmall),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Row(
                    spacing: 4,
                    children: [
                      Flexible(
                        child: Text(
                          under,
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (post.audience != Audience.everyone)
                        Icon(
                          post.audience == Audience.friends
                              ? Iconsax.profile_2user_copy
                              : Iconsax.user_tick_copy,
                          size: 13,
                          color: AppColors.textMuted,
                          semanticLabel: l10n.audienceName(post.audience.code),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.moreActions,
              onPressed: () => showPostMenu(context, post),
              icon: const Icon(Iconsax.more_copy, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// The number beside an icon; opens the list behind it.
class _Count extends StatelessWidget {
  const _Count({required this.count, required this.label, required this.onTap});

  final int count;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: Text(
            NumberFormat.compact().format(count),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ),
    ),
  );
}
