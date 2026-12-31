import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_picture.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/router/routes.dart';
import '../../../posts/data/models.dart';
import '../../../posts/presentation/providers/posts.dart';
import '../pages/reel_viewer_page.dart';

/// Reels of a list as cover squares, three in a row. Own processing or failed reels show
/// their state; tapping a ready one opens the full-screen player at that reel.
class ReelGrid extends ConsumerWidget {
  const ReelGrid({
    required this.path,
    this.header = const [],
    this.footer,
    this.emptyTitle,
    this.emptyBody,
    this.onRefresh,
    super.key,
  });

  final String path;
  final List<Widget> header;
  final Widget? footer;
  final String? emptyTitle;
  final String? emptyBody;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = postListProvider(path);
    final store = ref.watch(postStoreProvider);
    final list = ref
        .watch(provider)
        .whenData((page) => page.withItems([...page.items.where(store.containsKey)]));
    return PagedView(
      list: list,
      columns: 3,
      header: header,
      footer: footer,
      onRefresh: () {
        onRefresh?.call();
        return ref.refreshQuietly(provider.future);
      },
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      skeleton: const Center(child: CircularProgressIndicator()),
      empty: EmptyView(
        icon: Iconsax.video_square,
        title: emptyTitle ?? l10n.reelsEmptyTitle,
        body: emptyBody ?? l10n.reelsEmptyBody,
      ),
      itemBuilder: (_, id) => _Square(key: ValueKey(id), id: id, path: path),
    );
  }
}

class _Square extends ConsumerStatefulWidget {
  const _Square({required this.id, required this.path, super.key});

  final String id;
  final String path;

  @override
  ConsumerState<_Square> createState() => _SquareState();
}

class _SquareState extends ConsumerState<_Square> {
  bool _retrying = false;

  Future<void> _open(Post post) async {
    final video = post.video;
    final l10n = AppLocalizations.of(context);
    if (video == null) return;
    if (video.isReady) {
      final ids = ref.read(postListProvider(widget.path)).value?.items ?? const [];
      final index = ids.indexOf(widget.id);
      unawaited(context.push(
        Routes.reelView,
        extra: ReelViewerArgs(widget.path, index < 0 ? 0 : index),
      ));
    } else if (video.isFailed) {
      setState(() => _retrying = true);
      await ref
          .read(postStoreProvider.notifier)
          .retryReelMedia(post.id, video.mediaId)
          .catchError((_) {});
      if (mounted) setState(() => _retrying = false);
    } else {
      showNotice(context, l10n.reelStillProcessing);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final post = ref.watch(postProvider(widget.id));
    if (post == null) return const SizedBox.shrink();
    final video = post.video;
    final poster = video?.poster;

    return Semantics(
      button: true,
      label: '${post.author.name}. ${post.caption ?? ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _open(post),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (poster != null)
              AppPicture(poster)
            else
              const ColoredBox(color: AppColors.field),
            if (video?.isReady ?? false)
              const Positioned(
                top: 6,
                right: 6,
                child: Icon(Iconsax.play, size: 16, color: Colors.white),
              ),
            if (video != null && !video.isReady)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black38,
                  child: Center(
                    child: _retrying
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                video.isFailed ? Iconsax.refresh : Iconsax.clock,
                                color: Colors.white,
                                size: 22,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                video.isFailed ? l10n.retry : l10n.reelProcessingShort,
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
