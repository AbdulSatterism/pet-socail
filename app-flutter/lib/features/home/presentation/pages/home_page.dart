import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_shell.dart';
import '../../../core/presentation/widgets/app_skeleton.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/router/routes.dart';
import '../../../posts/presentation/providers/posts.dart';
import '../../../posts/presentation/widgets/post_card.dart';
import '../../../posts/presentation/widgets/publish_status.dart';
import '../../../stories/presentation/providers/stories.dart';
import '../../../stories/presentation/widgets/story_row_view.dart';

/// Stories and the ranked feed.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final feed = postListProvider('/feed');
    return TabScaffold(
      body: PagedView(
        list: ref.watch(feed),
        header: const [_ShareBox(), StoryRowView(), PublishStatus()],
        onRefresh: () {
          ref.invalidate(storyRowProvider);
          return ref.refreshQuietly(feed.future);
        },
        onLoadMore: () => ref.read(feed.notifier).loadMore(),
        skeleton: const _FeedSkeleton(),
        empty: EmptyView(
          icon: Iconsax.home_2,
          title: l10n.homeEmptyTitle,
          body: l10n.homeEmptyBody,
        ),
        itemBuilder: (_, id) => PostCard(key: ValueKey(id), id: id),
      ),
    );
  }
}

/// Looks like an input and opens the composer.
class _ShareBox extends StatelessWidget {
  const _ShareBox();

  @override
  Widget build(BuildContext context) {
    void open() => context.push(Routes.newPost);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Semantics(
        button: true,
        label: l10n.postNew,
        excludeSemantics: true,
        onTap: open,
        child: Material(
          color: AppColors.surface,
          shape: const StadiumBorder(side: BorderSide(color: AppColors.buttonSecondary)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(l10n.shareHint),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedSkeleton extends StatelessWidget {
  const _FeedSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(16),
    child: Column(
      spacing: 12,
      children: [
        Row(
          spacing: 10,
          children: [
            AppSkeleton(width: 40, height: 40, radius: 20),
            Expanded(child: AppSkeleton(height: 30)),
          ],
        ),
        AppSkeleton(height: 300),
        AppSkeleton(),
      ],
    ),
  );
}
