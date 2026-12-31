import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../auth/presentation/widgets/select_field.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/router/routes.dart';
import '../../../posts/presentation/pages/composer_page.dart';
import '../../../social/presentation/widgets/profile_actions.dart';
import '../../data/models.dart';
import '../providers/chat_room.dart';
import '../providers/outbox.dart';
import '../widgets/chat_tile.dart';
import '../widgets/message_bubble.dart';

/// The chat with one profile. It opens before the first message too.
class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({required this.otherId, super.key});

  final String otherId;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

enum _Menu { mute, delete, profile }

class _ChatPageState extends ConsumerState<ChatPage> {
  final _text = TextEditingController();
  Timer? _typingStops;

  ChatRoom get _room => ref.read(chatRoomProvider(widget.otherId).notifier);

  @override
  void dispose() {
    _typingStops?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _typingStops?.cancel();
    if (value.trim().isEmpty) return _room.tellTyping(on: false);
    _room.tellTyping(on: true);
    _typingStops = Timer(const Duration(seconds: 4), () => _room.tellTyping(on: false));
  }

  void _send() {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    ref
        .read(outboxProvider.notifier)
        .add(to: widget.otherId, kind: MessageKind.text, body: body);
    _text.clear();
    _typingStops?.cancel();
    _room.tellTyping(on: false);
  }

  Future<void> _photo() async {
    final l10n = AppLocalizations.of(context);
    final source = await showOptions(
      context,
      title: l10n.chatPhoto,
      options: const [ImageSource.camera, ImageSource.gallery],
      nameOf: (s) => s == ImageSource.camera ? l10n.photoCamera : l10n.photoGallery,
    );
    if (source == null) return;
    try {
      final file = await postPicker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      ref
          .read(outboxProvider.notifier)
          .add(to: widget.otherId, kind: MessageKind.image, filePath: file.path);
    } on PlatformException {
      if (mounted) showNotice(context, l10n.errorUnknown);
    }
  }

  void _leave() {
    if (mounted && context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final provider = chatRoomProvider(widget.otherId);
    final loading = ref.watch(provider);
    final room = loading.value;
    final chat = room?.chat;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: room == null
            ? null
            : InkWell(
                onTap: () => context.push(Routes.profileOf(room.other.id)),
                child: Row(
                  spacing: 10,
                  children: [
                    PresenceAvatar(
                      name: room.other.name,
                      imageUrl: room.other.avatarUrl,
                      online: chat?.online ?? false,
                      size: 38,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            room.other.name,
                            style: text.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (room.typing || (chat?.online ?? false))
                            Text(
                              room.typing ? l10n.typing : l10n.online,
                              style: text.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          if (room != null)
            PopupMenuButton<_Menu>(
              tooltip: l10n.moreActions,
              icon: const Icon(Iconsax.more_circle_copy),
              onSelected: (choice) async {
                switch (choice) {
                  case _Menu.mute:
                    await runAction(context, () => _room.setMuted(!chat!.muted));
                  case _Menu.delete:
                    if (await confirmDeleteChat(context, ref, chat!)) _leave();
                  case _Menu.profile:
                    if (await showProfileActions(context, room.other.id)) _leave();
                }
              },
              itemBuilder: (_) => [
                if (chat != null) ...[
                  PopupMenuItem(
                    value: _Menu.mute,
                    child: Text(chat.muted ? l10n.chatUnmute : l10n.chatMute),
                  ),
                  PopupMenuItem(value: _Menu.delete, child: Text(l10n.chatDelete)),
                ],
                PopupMenuItem(
                  value: _Menu.profile,
                  child: Text(l10n.aboutProfile(room.other.name)),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: room == null
            ? loading.hasError && !loading.isLoading
                  ? ErrorView(error: loading.error!, onRetry: () => ref.invalidate(provider))
                  : const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(child: _Messages(room: room)),
                  if (chat?.isRequest ?? false)
                    _RequestBar(
                      room: room,
                      onAccept: () => runAction(context, _room.accept),
                      onDelete: () async {
                        if (await confirmDeleteChat(context, ref, chat!)) _leave();
                      },
                    ),
                  if (chat?.isWaiting ?? false)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Text(
                        l10n.requestWaits(room.other.name),
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                    ),
                  const Divider(height: 1, color: AppColors.field),
                  if (!room.canWrite)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.chatClosed, textAlign: TextAlign.center),
                    )
                  else
                    _Input(
                      controller: _text,
                      onChanged: _onChanged,
                      onSend: _send,
                      onPhoto: _photo,
                    ),
                ],
              ),
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.onChanged,
    required this.onSend,
    required this.onPhoto,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 4,
        children: [
          IconButton(
            tooltip: l10n.chatPhoto,
            onPressed: onPhoto,
            icon: const Icon(Iconsax.gallery_copy, color: AppColors.textMuted),
          ),
          Expanded(
            child: Semantics(
              label: l10n.message,
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                maxLength: 4000,
                textCapitalization: TextCapitalization.sentences,
                onChanged: onChanged,
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: l10n.messageHint,
                  fillColor: AppColors.field,
                ),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (_, _) => IconButton.filled(
              tooltip: l10n.send,
              onPressed: controller.text.trim().isEmpty ? null : onSend,
              icon: const Icon(Iconsax.send_1, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestBar extends StatelessWidget {
  const _RequestBar({required this.room, required this.onAccept, required this.onDelete});

  final ChatRoomState room;
  final VoidCallback onAccept;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      color: AppColors.primary50,
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 12,
        children: [
          Text(l10n.requestQuestion(room.other.name), textAlign: TextAlign.center),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: AppButton(
                  label: l10n.delete,
                  kind: AppButtonKind.secondary,
                  onPressed: onDelete,
                ),
              ),
              Expanded(child: AppButton(label: l10n.accept, onPressed: onAccept)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Newest at the bottom; scrolling up loads older ones.
class _Messages extends ConsumerWidget {
  const _Messages({required this.room});

  final ChatRoomState room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final own = ref.watch(activeProfileIdProvider);
    final otherId = room.other.id;
    final notifier = ref.read(chatRoomProvider(otherId).notifier);
    final messages = room.messages;
    final arrived = {for (final m in messages) m.clientId};
    final waiting = [
      ...ref
          .watch(outboxProvider)
          .where(
            (m) => m.to == otherId && m.profileId == own && !arrived.contains(m.clientId),
          ),
    ].reversed.toList();

    // Shown means read, but only while the user really looks at this page.
    final looking =
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
    if (looking) WidgetsBinding.instance.addPostFrameCallback((_) => notifier.markRead());

    if (messages.isEmpty && waiting.isEmpty) {
      return EmptyView(
        icon: Iconsax.message,
        title: l10n.chatStart(room.other.name),
        body: '',
      );
    }
    final lastOwn = messages.where((m) => m.senderId == own).firstOrNull;
    final seenAt = room.chat?.otherReadAt;

    return NotificationListener<ScrollNotification>(
      onNotification: (scroll) {
        if (scroll.metrics.extentAfter < 400) notifier.loadOlder();
        return false;
      },
      child: ListView.builder(
        reverse: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: waiting.length + messages.length + (room.olderCursor == null ? 0 : 1),
        itemBuilder: (context, index) {
          if (index < waiting.length) {
            final message = waiting[index];
            return OutBubble(key: ValueKey(message.clientId), message: message);
          }
          final i = index - waiting.length;
          if (i == messages.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final message = messages[i];
          final older = i + 1 < messages.length ? messages[i + 1] : null;
          final startsDay =
              older == null ||
              !DateUtils.isSameDay(older.createdAt.toLocal(), message.createdAt.toLocal());
          final seen = seenAt != null && !seenAt.isBefore(message.createdAt);
          return Column(
            key: ValueKey(message.clientId),
            children: [
              if (startsDay) _Day(message.createdAt.toLocal()),
              SizedBox(
                width: double.infinity,
                child: MessageBubble(
                  message: message,
                  mine: message.senderId == own,
                  otherId: otherId,
                  status: message == lastOwn && waiting.isEmpty
                      ? (seen ? l10n.messageSeen : l10n.messageSent)
                      : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final label = DateUtils.isSameDay(day, now)
        ? l10n.today
        : DateUtils.isSameDay(day, now.subtract(const Duration(days: 1)))
        ? l10n.yesterday
        : MaterialLocalizations.of(context).formatMediumDate(day);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(label, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
