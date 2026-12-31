import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/dio_client.dart';
import '../../../core/services/socket_service.dart';
import '../../../social/data/models.dart';
import '../../data/models.dart';
import 'chats.dart';
import 'outbox.dart';

part 'chat_room.g.dart';

class ChatRoomState {
  const ChatRoomState({
    required this.other,
    required this.canWrite,
    this.chat,
    this.messages = const [],
    this.olderCursor,
    this.loadingOlder = false,
    this.typing = false,
  });

  final ProfileSummary other;
  final bool canWrite;

  /// Null until the first message.
  final Chat? chat;

  /// Newest first.
  final List<ChatMessage> messages;
  final String? olderCursor;
  final bool loadingOlder;

  /// The other side is writing.
  final bool typing;

  ChatRoomState copyWith({
    Chat? chat,
    bool? canWrite,
    List<ChatMessage>? messages,
    String? Function()? olderCursor,
    bool? loadingOlder,
    bool? typing,
  }) => ChatRoomState(
    other: other,
    canWrite: canWrite ?? this.canWrite,
    chat: chat ?? this.chat,
    messages: messages ?? this.messages,
    olderCursor: olderCursor == null ? this.olderCursor : olderCursor(),
    loadingOlder: loadingOlder ?? this.loadingOlder,
    typing: typing ?? this.typing,
  );
}

/// The open chat with one profile.
@riverpod
class ChatRoom extends _$ChatRoom {
  Timer? _typingEnds;
  DateTime? _toldTyping;
  DateTime? _readUpTo;

  /// Messages after this moment may be missing.
  DateTime? _gapFrom;
  static final _start = DateTime.utc(2000);

  DioClient get _client => ref.read(dioClientProvider);
  SocketService get _socket => ref.read(socketServiceProvider);

  @override
  Future<ChatRoomState> build(String otherId) async {
    ref
      ..watch(activeProfileIdProvider)
      ..onDispose(() => _typingEnds?.cancel())
      ..listen(chatEventsProvider, (_, event) {
        if (event.value case final event?) _onEvent(event);
      })
      ..listen(sentMessagesProvider, (_, sent) {
        if (sent != null && sent.to == otherId) _onSent(sent.message);
      })
      ..listen(socketConnectedProvider, (before, now) {
        if (now.value == false) _markGap();
        if (before?.value == false && now.value == true) unawaited(_catchUp());
      });
    _readUpTo = null;
    _gapFrom = null;

    final json = await _client.get<Json>('/conversations/with/$otherId');
    final chat = json['chat'] == null ? null : Chat.fromJson(json['chat'] as Json);
    final page = chat == null ? null : await _client.getPage(_path(chat.id));
    return ChatRoomState(
      other: ProfileSummary.fromJson(json['other'] as Json),
      canWrite: json['canWrite'] as bool,
      chat: chat,
      messages: [...?page?.items.map(ChatMessage.fromJson)],
      olderCursor: page?.nextCursor,
    );
  }

  static String _path(String chatId) => '/conversations/$chatId/messages';

  /// Newest first, each message once, whichever way it came.
  static List<ChatMessage> _merge(List<ChatMessage> a, Iterable<ChatMessage> b) {
    final byId = {for (final m in a) m.id: m, for (final m in b) m.id: m};
    return [...byId.values]..sort((x, y) => y.createdAt.compareTo(x.createdAt));
  }

  void _change(ChatRoomState Function(ChatRoomState room) edit) {
    if (!ref.mounted) return;
    if (state.value case final room?) state = AsyncData(edit(room));
  }

  void _onSent(ChatMessage message) {
    final isNew = state.value?.chat == null;
    _change((room) => room.copyWith(messages: _merge(room.messages, [message])));
    // The first message made the chat; an answer accepted the request.
    if (isNew || (state.value?.chat?.isRequest ?? false)) unawaited(_loadChat());
  }

  void _onEvent(SocketEvent event) {
    final room = state.value;
    if (room == null) return;
    final data = event.data;
    final mine = room.chat != null && data['conversationId'] == room.chat!.id;
    switch (event.name) {
      case 'message:new':
        final message = ChatMessage.fromJson(Map.from(data['message'] as Map));
        final own = ref.read(activeProfileIdProvider);
        final isHere = message.conversationId == room.chat?.id;
        if (!isHere && message.senderId != otherId) return;
        _change(
          (room) => room.copyWith(
            messages: _merge(room.messages, [message]),
            typing: message.senderId == own ? null : false,
          ),
        );
        // New here, or the answer that opens the chat for both.
        if (!isHere || (room.chat?.isWaiting ?? false)) unawaited(_loadChat());
      case 'message:read' when mine:
        final at = DateTime.parse(data['at'] as String);
        _change((room) => room.copyWith(chat: room.chat!.copyWith(otherReadAt: at)));
      case 'typing' when mine:
        final on = data['on'] == true;
        _typingEnds?.cancel();
        // The stop can get lost.
        if (on) {
          _typingEnds = Timer(
            const Duration(seconds: 6),
            () => _change((room) => room.copyWith(typing: false)),
          );
        }
        _change((room) => room.copyWith(typing: on));
      case 'presence' when (data['profileIds'] as List?)?.contains(otherId) ?? false:
        final online = data['online'] == true;
        _change((room) => room.copyWith(chat: room.chat?.copyWith(online: online)));
    }
  }

  Future<void> _loadChat() async {
    try {
      final json = await _client.get<Json>('/conversations/with/$otherId');
      _change(
        (room) => room.copyWith(
          canWrite: json['canWrite'] as bool,
          chat: json['chat'] == null ? null : Chat.fromJson(json['chat'] as Json),
        ),
      );
    } on ApiException {
      // The next event or connection tries again.
    }
  }

  /// Remembers the last message from before the connection was lost. Own messages that go
  /// out right after a reconnect are newer than the ones that were missed.
  void _markGap() {
    final room = state.value;
    if (room == null || _gapFrom != null) return;
    _gapFrom = room.messages.firstOrNull?.createdAt ?? _start;
  }

  /// Fetches everything that came while there was no connection, in order. The mark stays
  /// until all of it is here, so a second interruption leaves no hole.
  Future<void> _catchUp() async {
    _markGap(); // before anything else can add a message
    await _loadChat();
    final from = _gapFrom;
    final chat = state.value?.chat;
    if (from == null || chat == null) return;
    final since = '${_path(chat.id)}?after=${from.toUtc().toIso8601String()}';
    try {
      String? cursor;
      do {
        final page = await _client.getPage(since, cursor: cursor);
        _change(
          (room) => room.copyWith(
            messages: _merge(room.messages, page.items.map(ChatMessage.fromJson)),
          ),
        );
        cursor = page.nextCursor;
      } while (cursor != null && ref.mounted);
      _gapFrom = null;
    } on ApiException {
      // The next connection goes on from the same mark.
    }
  }

  Future<void> loadOlder() async {
    final room = state.value;
    final cursor = room?.olderCursor;
    if (room == null || cursor == null || room.loadingOlder) return;
    _change((room) => room.copyWith(loadingOlder: true));
    try {
      final page = await _client.getPage(_path(room.chat!.id), cursor: cursor);
      _change(
        (room) => room.copyWith(
          messages: _merge(room.messages, page.items.map(ChatMessage.fromJson)),
          olderCursor: () => page.nextCursor,
          loadingOlder: false,
        ),
      );
    } on ApiException {
      _change((room) => room.copyWith(loadingOlder: false));
    }
  }

  /// Called while the newest message can be seen.
  Future<void> markRead() async {
    final room = state.value;
    final chat = room?.chat;
    final own = ref.read(activeProfileIdProvider);
    final last = room?.messages.where((m) => m.senderId != own).firstOrNull;
    if (chat == null || last == null || own == null) return;
    if (_readUpTo != null && !last.createdAt.isAfter(_readUpTo!)) return;
    final before = _readUpTo;
    _readUpTo = last.createdAt;
    try {
      await _socket.request('message:read', {
        'profileId': own,
        'conversationId': chat.id,
        'at': last.createdAt.toUtc().toIso8601String(),
      });
      if (ref.mounted) ref.invalidate(chatListProvider);
    } on ApiException {
      _readUpTo = before;
    }
  }

  /// Tells the other side at most every three seconds.
  void tellTyping({required bool on}) {
    final chat = state.value?.chat;
    final own = ref.read(activeProfileIdProvider);
    if (chat == null || own == null) return;
    final now = DateTime.now();
    if (on) {
      if (_toldTyping != null && now.difference(_toldTyping!).inSeconds < 3) return;
      _toldTyping = now;
    } else {
      if (_toldTyping == null) return;
      _toldTyping = null;
    }
    _socket.tell(on ? 'typing:start' : 'typing:stop', {
      'profileId': own,
      'conversationId': chat.id,
    });
  }

  Future<void> accept() async {
    final chat = await ref.read(chatActionsProvider).accept(state.requireValue.chat!.id);
    _change((room) => room.copyWith(chat: chat));
  }

  Future<void> setMuted(bool muted) async {
    final id = state.requireValue.chat!.id;
    final chat = await ref.read(chatActionsProvider).setMuted(id, muted);
    _change((room) => room.copyWith(chat: chat));
  }

  Future<void> deleteForMe(String messageId) async {
    await _client.delete<void>('/messages/$messageId');
    _change(
      (room) => room.copyWith(messages: [...room.messages.where((m) => m.id != messageId)]),
    );
    if (ref.mounted) ref.invalidate(chatListProvider);
  }
}
