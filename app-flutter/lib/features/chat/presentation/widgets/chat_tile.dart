import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/time_ago.dart';
import '../../../core/router/routes.dart';
import '../../data/models.dart';
import '../providers/chats.dart';

/// Avatar with a dot while the other side is online.
class PresenceAvatar extends StatelessWidget {
  const PresenceAvatar({
    required this.name,
    required this.online,
    this.imageUrl,
    this.size = 48,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final bool online;
  final double size;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeSemantics(child: AppAvatar(name: name, imageUrl: imageUrl, size: size)),
      if (online)
        Positioned(
          right: 0,
          bottom: 0,
          child: Semantics(
            label: AppLocalizations.of(context).online,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: AppColors.online,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
        ),
    ],
  );
}

/// One row of the chat list. A long press mutes or deletes.
class ChatTile extends ConsumerWidget {
  const ChatTile({required this.chat, super.key});

  final Chat chat;

  String _preview(AppLocalizations l10n, String? own) {
    final message = chat.lastMessage;
    if (message == null) return '';
    final text = message.removed
        ? l10n.messageRemoved
        : switch (message.kind) {
            MessageKind.image => l10n.chatPhoto,
            MessageKind.post => l10n.chatPost,
            MessageKind.storyReply => '${l10n.chatStory}: ${message.body ?? ''}',
            _ => message.body ?? '',
          };
    return message.senderId == own ? l10n.messageYou(text) : text;
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(chatActionsProvider);
    final delete = await showAppSheet<bool>(
      context,
      title: chat.other.name,
      builder: (sheet) => Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(chat.muted ? l10n.chatUnmute : l10n.chatMute),
            onTap: () => Navigator.of(sheet).pop(false),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.chatDelete, style: const TextStyle(color: AppColors.danger)),
            onTap: () => Navigator.of(sheet).pop(true),
          ),
        ],
      ),
    );
    if (delete == null || !context.mounted) return;
    if (delete) return confirmDeleteChat(context, ref, chat).then((_) {});
    await runAction(context, () => actions.setMuted(chat.id, !chat.muted));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final unread = chat.unreadCount > 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: PresenceAvatar(
        name: chat.other.name,
        imageUrl: chat.other.avatarUrl,
        online: chat.online,
      ),
      title: Row(
        spacing: 4,
        children: [
          Flexible(
            child: Text(
              chat.other.name,
              style: text.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (chat.muted)
            const Icon(Iconsax.notification_bing_copy, size: 14, color: AppColors.textMuted),
        ],
      ),
      subtitle: Text(
        _preview(l10n, ref.watch(activeProfileIdProvider)),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: unread ? text.titleSmall : text.bodySmall,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 4,
        children: [
          Text(timeAgo(context, chat.lastMessageAt), style: text.bodySmall),
          if (unread)
            Badge(
              backgroundColor: AppColors.primary,
              label: Text(
                '${chat.unreadCount}',
                semanticsLabel: l10n.unread(chat.unreadCount),
              ),
            ),
        ],
      ),
      onTap: () => context.push(Routes.chat(chat.other.id)),
      onLongPress: () => _menu(context, ref),
    );
  }
}

/// Returns true when it is gone.
Future<bool> confirmDeleteChat(BuildContext context, WidgetRef ref, Chat chat) async {
  final l10n = AppLocalizations.of(context);
  final actions = ref.read(chatActionsProvider);
  final sure = await askFirst(
    context,
    title: l10n.chatDeleteQuestion(chat.other.name),
    action: l10n.chatDelete,
  );
  return sure && context.mounted && await runAction(context, () => actions.delete(chat.id));
}
