import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/services/api_exception.dart';
import '../../../reels/presentation/widgets/reel_feed.dart';
import '../providers/posts.dart';
import '../widgets/comments_view.dart';
import '../widgets/post_card.dart';

/// One post with its comments, also opened by a shared link.
class PostPage extends ConsumerStatefulWidget {
  const PostPage({required this.id, super.key});

  final String id;

  @override
  ConsumerState<PostPage> createState() => _PostPageState();
}

class _PostPageState extends ConsumerState<PostPage> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      await ref.read(postStoreProvider.notifier).load(widget.id);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final post = ref.watch(postProvider(widget.id));
    // Closes when the post is deleted from here.
    ref.listen(postProvider(widget.id), (before, now) {
      if (before != null && now == null && context.canPop()) context.pop();
    });
    final error = _error;
    final gone = error is ApiException && error.status == 404;
    // A shared reel opens in the full-screen player, with its comments on the sheet.
    if (post != null && post.isReel) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: ReelFeed(
          ids: [widget.id],
          onTop: BackButton(
            color: Colors.white,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.postOne),
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
      ),
      body: SafeArea(
        child: gone
            ? EmptyView(icon: Iconsax.gallery_slash, title: l10n.postGone, body: '')
            : post != null
            ? CommentsView(
                postId: widget.id,
                header: [PostCard(id: widget.id, isPage: true)],
              )
            : error != null
            ? ErrorView(error: error, onRetry: _load)
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
