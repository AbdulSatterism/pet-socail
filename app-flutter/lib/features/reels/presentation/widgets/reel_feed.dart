import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../posts/presentation/providers/posts.dart';
import 'reel_item.dart';

/// A vertical, full-screen stack of reels. Give a list [path] to page through a feed, or a
/// fixed set of [ids] (a shared reel). Only the reel on screen plays, and the next one is
/// ready to go. [onTop] is painted over the video (a top bar or back button).
class ReelFeed extends ConsumerStatefulWidget {
  const ReelFeed({this.path, this.ids, this.initialIndex = 0, this.onTop, super.key})
    : assert(path != null || ids != null, 'give a path or ids');

  final String? path;
  final List<String>? ids;
  final int initialIndex;
  final Widget? onTop;

  @override
  ConsumerState<ReelFeed> createState() => _ReelFeedState();
}

class _ReelFeedState extends ConsumerState<ReelFeed> {
  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _visible = true;
  bool _resumed = true;
  AppLifecycleListener? _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onStateChange: (s) =>
          setState(() => _resumed = s == AppLifecycleState.resumed),
    );
  }

  @override
  void dispose() {
    _life?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(postStoreProvider);
    final Widget inner;
    if (widget.ids case final ids?) {
      inner = _pager([...ids.where(store.containsKey)]);
    } else {
      final provider = postListProvider(widget.path!);
      final list = ref
          .watch(provider)
          .whenData((page) => page.withItems([...page.items.where(store.containsKey)]));
      inner = list.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Colors.white70)),
        error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(provider)),
        data: (page) =>
            _pager(page.items, onNearEnd: () => ref.read(provider.notifier).loadMore()),
      );
    }

    return ColoredBox(
      color: Colors.black,
      child: VisibilityDetector(
        key: Key('reel-feed-${widget.path ?? 'ids'}-${widget.initialIndex}'),
        onVisibilityChanged: (info) {
          if (mounted) setState(() => _visible = info.visibleFraction > 0.5);
        },
        child: inner,
      ),
    );
  }

  Widget _pager(List<String> ids, {VoidCallback? onNearEnd}) {
    final l10n = AppLocalizations.of(context);
    if (ids.isEmpty) {
      return Center(
        child: EmptyView(
          icon: Icons.videocam_off_outlined,
          title: l10n.reelsEmptyTitle,
          body: l10n.reelsEmptyBody,
        ),
      );
    }
    return Stack(
      children: [
        PageView.builder(
          controller: _controller,
          scrollDirection: Axis.vertical,
          itemCount: ids.length,
          onPageChanged: (i) {
            setState(() => _index = i);
            if (onNearEnd != null && i >= ids.length - 2) onNearEnd();
          },
          itemBuilder: (_, i) => ReelItem(
            key: ValueKey(ids[i]),
            id: ids[i],
            active: i == _index,
            playing: _visible && _resumed,
          ),
        ),
        if (widget.onTop != null)
          Positioned(top: 0, left: 0, right: 0, child: SafeArea(child: widget.onTop!)),
      ],
    );
  }
}
