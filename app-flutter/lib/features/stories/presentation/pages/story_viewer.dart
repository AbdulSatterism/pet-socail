import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../chat/data/models.dart';
import '../../../chat/presentation/providers/outbox.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_picture.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/time_ago.dart';
import '../../../social/data/models.dart';
import '../../../social/presentation/widgets/profile_list_view.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../data/models.dart';
import '../providers/stories.dart';

Future<void> openStories(BuildContext context, List<StoryGroup> groups, int start) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => StoryViewer(groups: groups, start: start),
      ),
    );

/// Plays the stories of one author after the other. Tap right or left to move, hold to
/// pause, swipe down to close.
class StoryViewer extends ConsumerStatefulWidget {
  const StoryViewer({required this.groups, required this.start, super.key});

  final List<StoryGroup> groups;
  final int start;

  @override
  ConsumerState<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends ConsumerState<StoryViewer> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 5))
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _next();
    });

  final _reply = TextEditingController();

  /// The story waits while the user writes.
  late final FocusNode _replyFocus = FocusNode()
    ..addListener(() => _replyFocus.hasFocus ? _clock.stop() : _play());

  /// What changed here: paws and seen marks, by story id.
  final _changed = <String, Story>{};
  late int _group = widget.start;
  int _index = 0;
  bool _started = false;

  List<Story> get _stories => widget.groups[_group].stories;
  Story get _story => _changed[_stories[_index].id] ?? _stories[_index];
  ProfileSummary get _author => widget.groups[_group].author;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _openGroup(_group);
  }

  @override
  void dispose() {
    _replyFocus.dispose();
    _reply.dispose();
    _clock.dispose();
    super.dispose();
  }

  /// Starts at the first story that was not seen.
  void _openGroup(int group) {
    _group = group;
    final fresh = _stories.indexWhere((story) => !story.seen);
    _index = fresh < 0 ? 0 : fresh;
    unawaited(_show());
  }

  Future<void> _show() async {
    final story = _story;
    _clock.reset();
    if (story.isOver) return _next();
    if (!_author.relation.isOwn && !story.seen) {
      _changed[story.id] = story.copyWith(seen: true);
      // Not worth a message when it fails.
      unawaited(ref.read(storyActionsProvider).markSeen(story.id).catchError((_) {}));
    }
    // The time runs only while the picture can be seen.
    await precacheImage(AppPicture.provider(story.picture.url), context, onError: (_, _) {});
    if (mounted && _story.id == story.id) _play();
  }

  /// With a screen reader the user moves on; nothing runs away.
  void _play() {
    if (_replyFocus.hasFocus) return;
    if (!MediaQuery.accessibleNavigationOf(context)) _clock.forward();
  }

  void _next() {
    if (!mounted) return;
    if (_index + 1 < _stories.length) {
      setState(() => _index++);
      unawaited(_show());
    } else if (_group + 1 < widget.groups.length) {
      setState(() => _openGroup(_group + 1));
    } else {
      _close();
    }
  }

  void _previous() {
    setState(() {
      if (_index > 0) {
        _index--;
      } else if (_group > 0) {
        _group--;
        _index = _stories.length - 1;
      }
    });
    unawaited(_show());
  }

  void _close() {
    ref.invalidate(storyRowProvider);
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop();
  }

  /// Pauses while a sheet is open.
  Future<void> _during(Future<void> Function() action) async {
    _clock.stop();
    await action();
    if (mounted) _play();
  }

  Future<void> _paw() async {
    final before = _story;
    setState(() => _changed[before.id] = before.copyWith(pawed: !before.pawed));
    final worked = await runAction(context, () async {
      await ref.read(storyActionsProvider).setPaw(before.id, !before.pawed);
    });
    if (!worked && mounted) setState(() => _changed[before.id] = before);
  }

  Future<void> _delete() => _during(() async {
    final l10n = AppLocalizations.of(context);
    final sure = await askFirst(context, title: l10n.storyDelete, action: l10n.delete);
    if (!sure || !mounted) return;
    final id = _story.id;
    if (await runAction(context, () => ref.read(storyActionsProvider).delete(id)) && mounted) {
      _close();
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final story = _story;
    final own = _author.relation.isOwn;
    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) ref.invalidate(storyRowProvider);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Semantics(
                      image: true,
                      label: '${l10n.storyOf(_author.name)}. ${story.caption ?? ''}',
                      child: AppPicture(
                        key: ValueKey(story.id),
                        story.picture.url,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(child: _side(l10n.storyPrevious, _previous)),
                        Expanded(flex: 2, child: _side(l10n.storyNext, _next)),
                      ],
                    ),
                    Align(alignment: Alignment.topCenter, child: _top(story)),
                    if (story.caption case final caption?)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: IgnorePointer(
                          child: Container(
                            margin: const EdgeInsets.all(24),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0x99000000),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                caption,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white, fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: own
                      ? [
                          TextButton.icon(
                            onPressed: () => _during(() => _viewers(story)),
                            icon: const Icon(Iconsax.eye_copy, color: Colors.white),
                            label: Text(
                              l10n.storySeenBy(story.viewCount ?? 0),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          const Spacer(),
                          _icon(Iconsax.trash_copy, l10n.storyDelete, _delete),
                        ]
                      : [
                          Expanded(child: _replyField(l10n)),
                          _icon(
                            Iconsax.flag_copy,
                            l10n.report,
                            () => _during(
                              () => showReportSheet(context, ReportTarget.story, story.id),
                            ),
                          ),
                          _icon(
                            story.pawed ? Iconsax.pet : Iconsax.pet_copy,
                            story.pawed ? l10n.pawUndo : l10n.paw,
                            _paw,
                            color: story.pawed ? AppColors.primary : Colors.white,
                          ),
                        ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _replyField(AppLocalizations l10n) => Semantics(
    label: l10n.message,
    child: TextField(
      controller: _reply,
      focusNode: _replyFocus,
      maxLength: 1000,
      textInputAction: TextInputAction.send,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => _sendReply(),
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        hintText: l10n.storyReplyHint,
        fillColor: AppColors.field,
        suffixIcon: IconButton(
          tooltip: l10n.send,
          onPressed: _sendReply,
          icon: const Icon(Iconsax.send_2_copy, size: 20),
        ),
      ),
    ),
  );

  /// Goes into the chat with the author.
  void _sendReply() {
    final body = _reply.text.trim();
    if (body.isEmpty) return;
    ref
        .read(outboxProvider.notifier)
        .add(to: _author.id, kind: MessageKind.storyReply, refId: _story.id, body: body);
    _reply.clear();
    _replyFocus.unfocus();
    showNotice(context, AppLocalizations.of(context).storyReplied);
  }

  Widget _icon(IconData icon, String label, VoidCallback onTap, {Color color = Colors.white}) =>
      IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, color: color),
      );

  Widget _side(String label, VoidCallback onTap) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPressStart: (_) => _clock.stop(),
      onLongPressEnd: (_) => _play(),
      onVerticalDragEnd: (drag) {
        if ((drag.primaryVelocity ?? 0) > 200) _close();
      },
    ),
  );

  Widget _top(Story story) => Padding(
    padding: const EdgeInsets.all(8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _clock,
            builder: (_, _) => Row(
              spacing: 4,
              children: [
                for (var i = 0; i < _stories.length; i++)
                  Expanded(
                    child: LinearProgressIndicator(
                      value: i < _index
                          ? 1
                          : i == _index
                          ? _clock.value
                          : 0,
                      minHeight: 3,
                      color: AppColors.primary,
                      backgroundColor: Colors.white54,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Row(
          spacing: 8,
          children: [
            AppAvatar(name: _author.name, imageUrl: _author.avatarUrl, size: 36),
            Expanded(
              child: Text(
                '${_author.name}  ${timeAgo(context, story.createdAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  shadows: [Shadow(blurRadius: 6)],
                ),
              ),
            ),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.field,
                foregroundColor: AppColors.heading,
              ),
              tooltip: AppLocalizations.of(context).close,
              onPressed: _close,
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _viewers(Story story) {
    final l10n = AppLocalizations.of(context);
    return showTallSheet<void>(
      context,
      title: l10n.storyViewers,
      builder: (_) => ProfileListView(
        path: '/stories/${story.id}/viewers',
        emptyTitle: l10n.storySeenBy(0),
        trailing: (viewer) => viewer.pawed
            ? Icon(Iconsax.pet, color: AppColors.primary, semanticLabel: l10n.pawCount(1))
            : const SizedBox.shrink(),
      ),
    );
  }
}
