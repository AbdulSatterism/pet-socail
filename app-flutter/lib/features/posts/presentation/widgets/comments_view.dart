import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/presentation/widgets/time_ago.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/api_exception.dart';
import '../../../social/data/models.dart';
import '../../../social/presentation/widgets/profile_tile.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../data/models.dart';
import '../providers/comments.dart';
import '../providers/posts.dart';
import 'caption_text.dart';

Future<void> showComments(BuildContext context, String postId) => showTallSheet<void>(
  context,
  title: AppLocalizations.of(context).comments,
  builder: (_) => CommentsView(postId: postId),
);

/// The comments of a post with their replies, and the input below.
class CommentsView extends ConsumerStatefulWidget {
  const CommentsView({required this.postId, this.header = const [], super.key});

  final String postId;
  final List<Widget> header;

  @override
  ConsumerState<CommentsView> createState() => _CommentsViewState();
}

class _CommentsViewState extends ConsumerState<CommentsView> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// Comments whose replies are shown.
  final _open = <String>{};
  Comment? _answered;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _answer(Comment comment) {
    setState(() => _answered = comment);
    // The input may have the focus while its keyboard was closed with the back button.
    if (_focus.hasFocus) SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    _focus.requestFocus();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    final answered = _answered;
    final writer = ref.read(commentWriterProvider(widget.postId).notifier);
    _text.clear();
    setState(() {
      _answered = null;
      if (answered != null) _open.add(answered.parentId ?? answered.id);
    });
    final sent = await runAction(context, () => writer.send(body, answered: answered));
    // The words are not lost, unless something new was typed already.
    if (!sent && mounted && _text.text.isEmpty) {
      _text.text = body;
      setState(() => _answered = answered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = commentListProvider(commentsPath(widget.postId));
    ref.watch(commentWriterProvider(widget.postId));
    final post = ref.watch(postProvider(widget.postId));
    final me = ref.watch(meProvider)?.active;
    final mayWrite = !(post?.commentsLocked ?? false) || post?.author.id == me?.id;
    return Column(
      children: [
        Expanded(
          child: PagedView(
            list: ref.watch(provider),
            header: widget.header,
            onRefresh: () => ref.refreshQuietly(provider.future),
            onLoadMore: () => ref.read(provider.notifier).loadMore(),
            skeleton: const ProfileTilesSkeleton(),
            empty: EmptyView(
              icon: Iconsax.message,
              title: l10n.commentsEmptyTitle,
              body: mayWrite ? l10n.commentsEmptyBody : l10n.errorCommentsLocked,
            ),
            itemBuilder: (_, comment) => _Thread(
              key: ValueKey(comment.id),
              postId: widget.postId,
              comment: comment,
              isOpen: _open.contains(comment.id),
              onToggle: () => setState(
                () => _open.contains(comment.id)
                    ? _open.remove(comment.id)
                    : _open.add(comment.id),
              ),
              onAnswer: mayWrite ? _answer : null,
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.field),
        if (_answered case final answered?)
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.replyingTo(answered.author.name),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: l10n.cancel,
                  onPressed: () => setState(() => _answered = null),
                  icon: const Icon(Iconsax.close_circle_copy, size: 18),
                ),
              ],
            ),
          ),
        if (!mayWrite)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.errorCommentsLocked, textAlign: TextAlign.center),
          )
        else if (me != null)
          Padding(
            // Keeps the input, and its keyboard, when the row above appears.
            key: const ValueKey('input'),
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
            child: Row(
              spacing: 8,
              children: [
                ExcludeSemantics(
                  child: AppAvatar(name: me.name, imageUrl: me.avatarUrl, size: 36),
                ),
                Expanded(
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      isDense: true,
                      counterText: '',
                      hintText: _answered == null
                          ? l10n.commentAs(me.name)
                          : l10n.replyAs(me.name),
                    ),
                  ),
                ),
                ListenableBuilder(
                  listenable: _text,
                  builder: (_, _) => IconButton(
                    tooltip: l10n.send,
                    onPressed: _text.text.trim().isEmpty ? null : _send,
                    color: AppColors.primary,
                    icon: const Icon(Iconsax.send_1),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A comment and, when opened, its replies.
class _Thread extends ConsumerWidget {
  const _Thread({
    required this.postId,
    required this.comment,
    required this.isOpen,
    required this.onToggle,
    required this.onAnswer,
    super.key,
  });

  final String postId;
  final Comment comment;
  final bool isOpen;
  final VoidCallback onToggle;
  final void Function(Comment)? onAnswer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Widget link(String label, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(left: 60),
      child: TextButton(
        onPressed: onTap,
        child: Text(label, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
    final path = repliesPath(comment.id);
    final replies = isOpen ? ref.watch(commentListProvider(path)) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CommentRow(
          postId: postId,
          path: commentsPath(postId),
          comment: comment,
          onAnswer: onAnswer,
        ),
        if (!isOpen && comment.replyCount > 0)
          link(l10n.repliesView(comment.replyCount), onToggle),
        if (replies != null) ...[
          for (final reply in replies.value?.items ?? const <Comment>[])
            Padding(
              padding: const EdgeInsets.only(left: 44),
              child: _CommentRow(
                key: ValueKey(reply.id),
                postId: postId,
                path: path,
                comment: reply,
                onAnswer: onAnswer,
              ),
            ),
          if (replies.value == null && replies.hasError && !replies.isLoading)
            link(
              '${apiErrorText(l10n, replies.error!)} ${l10n.retry}',
              () => ref.invalidate(commentListProvider(path)),
            )
          else if (replies.value == null || replies.value!.loadingMore)
            const Padding(
              padding: EdgeInsets.fromLTRB(60, 8, 0, 8),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (replies.value!.hasMore)
            link(
              l10n.repliesMore,
              () => ref.read(commentListProvider(path).notifier).loadMore(),
            ),
          link(l10n.repliesHide, onToggle),
        ],
      ],
    );
  }
}

class _CommentRow extends ConsumerWidget {
  const _CommentRow({
    required this.postId,
    required this.path,
    required this.comment,
    required this.onAnswer,
    super.key,
  });

  final String postId;

  /// The list that holds this comment.
  final String path;
  final Comment comment;
  final void Function(Comment)? onAnswer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final author = comment.author;
    Widget small(String label, VoidCallback onTap) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
        child: Text(label, style: text.bodySmall),
      ),
    );
    return Opacity(
      opacity: comment.sending ? 0.5 : 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            ExcludeSemantics(
              child: AppAvatar(name: author.name, imageUrl: author.avatarUrl, size: 34),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => context.push(Routes.profileOf(author.id)),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: author.name, style: text.titleSmall),
                          TextSpan(
                            text: '  ${timeAgo(context, comment.createdAt)}',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  CaptionText(comment.body, expanded: true),
                  if (!comment.sending)
                    Wrap(
                      children: [
                        if (onAnswer != null) small(l10n.reply, () => onAnswer!(comment)),
                        if (comment.canDelete)
                          small(
                            l10n.delete,
                            () => runAction(
                              context,
                              () => ref
                                  .read(commentWriterProvider(postId).notifier)
                                  .delete(comment),
                            ),
                          ),
                        if (!author.relation.isOwn)
                          small(
                            l10n.report,
                            () => showReportSheet(context, ReportTarget.comment, comment.id),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            if (!comment.sending)
              Column(
                children: [
                  IconButton(
                    tooltip: comment.pawed ? l10n.pawUndo : l10n.paw,
                    onPressed: () => runAction(
                      context,
                      () => ref
                          .read(commentListProvider(path).notifier)
                          .setPaw(comment, !comment.pawed),
                    ),
                    icon: Icon(
                      comment.pawed ? Iconsax.pet : Iconsax.pet_copy,
                      size: 18,
                      color: comment.pawed ? AppColors.primary : AppColors.textMuted,
                    ),
                  ),
                  if (comment.reactionCount > 0)
                    Text(
                      '${comment.reactionCount}',
                      style: text.bodySmall,
                      semanticsLabel: l10n.pawCount(comment.reactionCount),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
