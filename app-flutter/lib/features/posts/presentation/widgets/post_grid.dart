import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_picture.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/router/routes.dart';
import '../providers/posts.dart';

/// Posts of any list as small squares, three in a row.
class PostGrid extends ConsumerWidget {
  const PostGrid({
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

  /// Loads what the header shows.
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = postListProvider(path);
    // Deleted posts leave no empty squares.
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
        icon: Iconsax.gallery,
        title: emptyTitle ?? l10n.noPostsTitle,
        body: emptyBody ?? l10n.noPostsBody,
      ),
      itemBuilder: (_, id) => _Square(key: ValueKey(id), id: id),
    );
  }
}

class _Square extends ConsumerWidget {
  const _Square({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = ref.watch(postProvider(id));
    if (post == null) return const SizedBox.shrink();
    final picture = post.pictures.firstOrNull;
    return Semantics(
      button: true,
      label: '${post.author.name}. ${post.caption ?? ''}',
      excludeSemantics: true,
      onTap: () => context.push(Routes.post(id)),
      child: InkWell(
        onTap: () => context.push(Routes.post(id)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picture != null)
              AppPicture(picture.thumbUrl)
            else
              ColoredBox(
                color: AppColors.primary50,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Center(
                    child: Text(
                      post.caption ?? '',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              ),
            if (post.pictures.length > 1)
              const Positioned(
                top: 6,
                right: 6,
                child: Icon(Iconsax.gallery, size: 16, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}
