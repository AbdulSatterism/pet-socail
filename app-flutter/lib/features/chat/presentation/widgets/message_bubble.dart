import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_picture.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/socket_service.dart';
import '../../../social/data/models.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../data/models.dart';
import '../providers/chat_room.dart';
import '../providers/outbox.dart';

/// One message. A long press opens copy, delete and report.
class MessageBubble extends ConsumerWidget {
  const MessageBubble({
    required this.message,
    required this.mine,
    required this.otherId,
    this.status,
    super.key,
  });

  final ChatMessage message;
  final bool mine;
  final String otherId;

  /// "Sent" or "Seen", under the last own message only.
  final String? status;

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final room = ref.read(chatRoomProvider(otherId).notifier);
    final choice = await showAppSheet<int>(
      context,
      title: l10n.moreActions,
      builder: (sheet) => Column(
        children: [
          for (final (i, label) in [
            (0, message.body == null ? null : l10n.messageCopy),
            (1, l10n.messageDeleteForMe),
            (2, mine || message.removed ? null : l10n.report),
          ])
            if (label != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                onTap: () => Navigator.of(sheet).pop(i),
              ),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case 0:
        await Clipboard.setData(ClipboardData(text: message.body!));
        if (context.mounted) showNotice(context, l10n.messageCopied);
      case 1:
        await runAction(context, () => room.deleteForMe(message.id));
      case 2:
        await showReportSheet(context, ReportTarget.message, message.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void menu() => _menu(context, ref);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(message.createdAt.toLocal()));
    return _Frame(
      mine: mine,
      below: status,
      onLongPress: menu,
      child: message.removed
          ? _Text(l10n.messageRemoved, mine: mine, time: time, faded: true)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.kind == MessageKind.post || message.kind == MessageKind.storyReply)
                  _Card(message: message, mine: mine),
                if (message.picture case final picture?)
                  Semantics(
                    image: true,
                    label: l10n.chatPhoto,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 220,
                        child: AspectRatio(
                          aspectRatio: (picture.width / picture.height).clamp(0.6, 1.8),
                          child: AppPicture(picture.url, width: 220),
                        ),
                      ),
                    ),
                  ),
                _Text(message.body, mine: mine, time: time),
              ],
            ),
    );
  }
}

/// A message that is still on this phone.
class OutBubble extends ConsumerWidget {
  const OutBubble({required this.message, super.key});

  final OutMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final outbox = ref.read(outboxProvider.notifier);
    final connected = ref.watch(socketConnectedProvider).value ?? false;
    final error = message.errorCode;
    final failed = error != null;

    Future<void> choose() async {
      final choice = await showAppSheet<bool>(
        context,
        title: apiErrorText(l10n, ApiException(error!)),
        builder: (sheet) => Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.retry),
              onTap: () => Navigator.of(sheet).pop(true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.delete, style: const TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      );
      if (choice == null) return;
      choice ? outbox.retry(message.clientId) : outbox.remove(message.clientId);
    }

    return _Frame(
      mine: true,
      faded: true,
      below: failed
          ? l10n.messageFailed
          : connected
          ? l10n.messageSending
          : l10n.messageWaiting,
      isError: failed,
      onTap: failed ? choose : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.filePath case final path?)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(path),
                width: 220,
                height: 220,
                fit: BoxFit.cover,
                cacheWidth: 660,
                errorBuilder: (_, _, _) => const SizedBox.square(
                  dimension: 220,
                  child: ColoredBox(color: AppColors.field),
                ),
              ),
            ),
          if (message.kind == MessageKind.post) _Text(l10n.chatPost, mine: true),
          _Text(message.body, mine: true),
        ],
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.mine,
    required this.child,
    this.below,
    this.isError = false,
    this.faded = false,
    this.onTap,
    this.onLongPress,
  });

  final bool mine;
  final Widget child;
  final String? below;
  final bool isError;
  final bool faded;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
    child: Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          child: Opacity(
            opacity: faded ? 0.7 : 1,
            child: Material(
              color: mine ? AppColors.primary : AppColors.field,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(mine ? 14 : 2),
                topRight: Radius.circular(mine ? 2 : 14),
                bottomLeft: const Radius.circular(14),
                bottomRight: const Radius.circular(14),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                child: Padding(padding: const EdgeInsets.all(4), child: child),
              ),
            ),
          ),
        ),
        if (below case final below?)
          Text(
            below,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: isError ? AppColors.danger : null),
          ),
      ],
    ),
  );
}

class _Text extends StatelessWidget {
  const _Text(this.text, {required this.mine, this.time, this.faded = false});

  final String? text;
  final bool mine;
  final String? time;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final color = mine ? Colors.white : AppColors.text;
    if (text == null && time == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        children: [
          if (text case final text?)
            Text(
              text,
              style: TextStyle(color: color, fontStyle: faded ? FontStyle.italic : null),
            ),
          if (time case final time?)
            Text(time, style: TextStyle(color: color.withValues(alpha: 0.75), fontSize: 11)),
        ],
      ),
    );
  }
}

/// The shared post, or the story that was answered.
class _Card extends StatelessWidget {
  const _Card({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final card = message.card;
    final isPost = message.kind == MessageKind.post;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isPost && card != null ? () => context.push(Routes.post(card.id)) : null,
        child: SizedBox(
          width: 220,
          child: card == null
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    isPost ? l10n.chatPostGone : l10n.chatStoryGone,
                    style: text.bodySmall,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (card.thumbUrl case final url?)
                      SizedBox(height: isPost ? 160 : 100, child: AppPicture(url, width: 220)),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            spacing: 4,
                            children: [
                              Icon(
                                isPost ? Iconsax.gallery_copy : Iconsax.story_copy,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              Flexible(child: Text(card.authorName, style: text.titleSmall)),
                            ],
                          ),
                          if (card.text case final caption?)
                            Text(
                              caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall,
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
}
