import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/dio_client.dart';
import '../../../posts/data/models.dart';
import '../../../posts/presentation/providers/posts.dart';
import '../../../posts/presentation/widgets/caption_text.dart';
import '../../../posts/presentation/widgets/comments_view.dart';
import '../../../social/data/models.dart';
import '../providers/reels.dart';

/// One reel: a looping video that fills the screen, with the actions down the right side
/// and the author, follow button and caption along the bottom.
class ReelItem extends ConsumerStatefulWidget {
  const ReelItem({required this.id, required this.active, required this.playing, super.key});

  final String id;

  /// This is the page the user is on.
  final bool active;

  /// The reels surface is in front and the app is awake.
  final bool playing;

  @override
  ConsumerState<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends ConsumerState<ReelItem> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _manualPause = false;
  bool _viewed = false;
  FollowState? _follow;

  Post? get _post => ref.read(postStoreProvider)[widget.id];

  bool get _shouldPlay => widget.active && widget.playing && !_manualPause;

  @override
  void initState() {
    super.initState();
    final video = _post?.video;
    if (video?.isReady ?? false) _setUp(video!.url!);
  }

  Future<void> _setUp(String url) async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(Env.resolve(url)));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(ref.read(reelMutedProvider) ? 0 : 1);
    } on Exception {
      return;
    }
    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() => _ready = true);
    _apply();
  }

  void _apply() {
    final controller = _controller;
    if (controller == null || !_ready) return;
    if (_shouldPlay) {
      controller.play();
      if (!_viewed) {
        _viewed = true;
        ref.read(postStoreProvider.notifier).recordReelView(widget.id);
      }
    } else {
      controller.pause();
    }
  }

  @override
  void didUpdateWidget(ReelItem old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.playing != widget.playing) {
      if (!widget.active) _manualPause = false;
      _apply();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _manualPause = !_manualPause);
    _apply();
  }

  Future<void> _follower(Post post) async {
    setState(() => _follow = FollowState.following);
    try {
      final json = await ref
          .read(dioClientProvider)
          .put<Map<String, dynamic>>('/profiles/${post.author.id}/follow');
      // A private profile turns the follow into a request.
      final state = (json['relation'] as Map<String, dynamic>?)?['follow'] as String?;
      if (mounted && state != null) {
        setState(() => _follow = FollowState.values.byName(state.toLowerCase()));
      }
    } on Exception {
      if (mounted) setState(() => _follow = FollowState.none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    ref.listen(reelMutedProvider, (_, muted) => controller?.setVolume(muted ? 0 : 1));
    final muted = ref.watch(reelMutedProvider);
    final post = ref.watch(postProvider(widget.id));
    if (post == null) return const ColoredBox(color: Colors.black);
    final video = post.video;

    return GestureDetector(
      onTap: _toggle,
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (video?.poster case final poster?)
              CachedNetworkImage(
                imageUrl: Env.resolve(poster),
                fit: BoxFit.cover,
                fadeInDuration: Duration.zero,
              ),
            if (_ready && controller != null)
              FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              )
            else
              const Center(child: CircularProgressIndicator(color: Colors.white70)),
            if (_manualPause && _ready)
              const Center(
                child: Icon(Iconsax.play, size: 72, color: Colors.white70),
              ),
            _Overlay(post: post, follow: _follow, muted: muted, onFollow: () => _follower(post)),
          ],
        ),
      ),
    );
  }
}

class _Overlay extends ConsumerWidget {
  const _Overlay({
    required this.post,
    required this.follow,
    required this.muted,
    required this.onFollow,
  });

  final Post post;
  final FollowState? follow;
  final bool muted;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(postStoreProvider.notifier);
    final own = post.author.id == ref.watch(activeProfileIdProvider);
    final state = follow ?? post.author.relation.follow;
    final showFollow = !own && state == FollowState.none;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.push(Routes.profileOf(post.author.id)),
                        child: Row(
                          children: [
                            AppAvatar(name: post.author.name, imageUrl: post.author.avatarUrl, size: 36),
                            const SizedBox(width: 8),
                            Text(
                              post.author.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                shadows: [Shadow(blurRadius: 6)],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showFollow) ...[
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: onFollow,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(l10n.follow),
                        ),
                      ],
                    ],
                  ),
                  if (post.caption case final caption? when caption.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    DefaultTextStyle(
                      style: const TextStyle(color: Colors.white, shadows: [Shadow(blurRadius: 6)]),
                      child: CaptionText(caption),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Action(
                  icon: post.pawed ? Iconsax.pet : Iconsax.pet_copy,
                  color: post.pawed ? AppColors.primary : Colors.white,
                  label: '${post.reactionCount}',
                  tooltip: l10n.paw,
                  onTap: () => store.setPaw(post.id, !post.pawed),
                ),
                _Action(
                  icon: Iconsax.message_copy,
                  color: Colors.white,
                  label: '${post.commentCount}',
                  tooltip: l10n.comments,
                  onTap: () => showComments(context, post.id),
                ),
                _Action(
                  icon: post.saved ? Iconsax.bookmark : Iconsax.archive_1_copy,
                  color: Colors.white,
                  label: '${post.viewCount}',
                  tooltip: l10n.save,
                  onTap: () => store.setSaved(post.id, !post.saved),
                ),
                _Action(
                  icon: muted ? Iconsax.volume_slash : Iconsax.volume_high_copy,
                  color: Colors.white,
                  tooltip: muted ? l10n.reelUnmute : l10n.reelMute,
                  onTap: () => ref.read(reelMutedProvider.notifier).toggle(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final Color color;
  final String? label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          icon: Icon(icon, color: color, size: 30, shadows: const [Shadow(blurRadius: 6)]),
        ),
        if (label != null)
          Text(
            label!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              shadows: [Shadow(blurRadius: 6)],
            ),
          ),
      ],
    ),
  );
}
