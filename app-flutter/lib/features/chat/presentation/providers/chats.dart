import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/paged.dart';
import '../../../core/services/dio_client.dart';
import '../../../core/services/socket_service.dart';
import '../../data/models.dart';

part 'chats.g.dart';

/// Chat events for the acting profile, presence for all.
@riverpod
Stream<SocketEvent> chatEvents(Ref ref) {
  final own = ref.watch(activeProfileIdProvider);
  return ref
      .watch(socketServiceProvider)
      .events
      .where((event) => event.name == 'presence' || event.data['profileId'] == own);
}

/// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.
@riverpod
class ChatList extends _$ChatList with PagedLoader<Chat> {
  Timer? _soon;

  @override
  Future<PagedItems<Chat>> build(String path) {
    ref
      ..watch(activeProfileIdProvider)
      ..onDispose(() => _soon?.cancel())
      ..listen(chatEventsProvider, (_, event) {
        if (event.value case final event?) _onEvent(event);
      })
      // Something may have been missed while the connection was gone.
      ..listen(socketConnectedProvider, (before, now) {
        if (before?.value == false && now.value == true) _refreshSoon();
      });
    return loadPage();
  }

  @override
  Future<PageOf<Chat>> fetch(String? cursor) async {
    final page = await ref.read(dioClientProvider).getPage(path, cursor: cursor);
    return PageOf([...page.items.map(Chat.fromJson)], page.nextCursor);
  }

  @override
  String idOf(Chat item) => item.id;

  void _onEvent(SocketEvent event) {
    switch (event.name) {
      case 'message:new':
        _refreshSoon();
      case 'presence':
        final ids = [...?(event.data['profileIds'] as List?)];
        final online = event.data['online'] == true;
        change(
          (chats) => [
            for (final chat in chats)
              ids.contains(chat.other.id) ? chat.copyWith(online: online) : chat,
          ],
        );
    }
  }

  /// Several messages at once load the list once.
  void _refreshSoon() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 300), ref.invalidateSelf);
  }

  void markRead(String chatId) => change(
    (chats) => [
      for (final chat in chats) chat.id == chatId ? chat.copyWith(unreadCount: 0) : chat,
    ],
  );
}

/// Actions on one chat, for the list and the chat page.
@Riverpod(keepAlive: true)
ChatActions chatActions(Ref ref) => ChatActions(ref);

class ChatActions {
  const ChatActions(this._ref);

  final Ref _ref;

  DioClient get _client => _ref.read(dioClientProvider);

  Future<Chat> accept(String id) async {
    final chat = Chat.fromJson(await _client.post<Json>('/conversations/$id/accept'));
    _ref.invalidate(chatListProvider);
    return chat;
  }

  Future<void> delete(String id) async {
    await _client.delete<void>('/conversations/$id');
    _ref.invalidate(chatListProvider);
  }

  Future<Chat> setMuted(String id, bool muted) async {
    final path = '/conversations/$id/mute';
    final chat = Chat.fromJson(
      muted ? await _client.put<Json>(path) : await _client.delete<Json>(path),
    );
    _ref.invalidate(chatListProvider);
    return chat;
  }
}
