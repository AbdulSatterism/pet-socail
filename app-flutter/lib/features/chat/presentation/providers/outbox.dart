import 'dart:async';
import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/auth_api.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/ids.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/app_storage.dart';
import '../../../core/services/logout_tasks.dart';
import '../../../core/services/socket_service.dart';
import '../../data/models.dart';

part 'outbox.g.dart';

/// Messages that the server does not have yet, oldest first. They are saved on the phone
/// and go out one after the other, so they arrive in the order they were written. The id
/// of a message never changes, so a lost answer cannot send it twice. The app listens
/// during a login; after that this must go, because it holds the live connection.
@riverpod
class Outbox extends _$Outbox {
  static const _pause = Duration(seconds: 3);
  bool _running = false;

  AppStorage get _storage => ref.read(appStorageProvider);

  @override
  List<OutMessage> build() {
    ref.listen(socketConnectedProvider, (_, connected) {
      if (connected.value ?? false) unawaited(_run());
    });
    final forget = ref.watch(logoutTasksProvider).forget..add(_forget);
    ref.onDispose(() => forget.remove(_forget));
    Timer.run(_restore);
    return const [];
  }

  /// The session has deleted the saved ones already.
  void _forget() => state = const [];

  Future<void> _restore() async {
    final saved = await _storage.read(Session.outboxKey);
    if (saved == null || !ref.mounted) return;
    final known = {for (final m in state) m.clientId};
    final messages = [
      for (final json in jsonDecode(saved) as List) OutMessage.fromJson(json as Json),
    ];
    state = [...messages.where((m) => !known.contains(m.clientId)), ...state];
    unawaited(_run());
  }

  void _set(List<OutMessage> messages) {
    if (!ref.mounted) return; // logged out while a message was on its way
    state = messages;
    unawaited(_storage.write(Session.outboxKey, messages.isEmpty ? null : jsonEncode(messages)));
  }

  void _replace(OutMessage message) =>
      _set([for (final m in state) m.clientId == message.clientId ? message : m]);

  void add({
    required String to,
    required MessageKind kind,
    String? body,
    String? refId,
    String? filePath,
  }) {
    final profileId = ref.read(activeProfileIdProvider);
    if (profileId == null) return;
    _set([
      ...state,
      OutMessage(
        clientId: newId(),
        profileId: profileId,
        to: to,
        kind: kind,
        body: body,
        refId: refId,
        filePath: filePath,
        createdAt: DateTime.now(),
      ),
    ]);
    unawaited(_run());
  }

  void remove(String clientId) => _set([...state.where((m) => m.clientId != clientId)]);

  void retry(String clientId) {
    final message = state.where((m) => m.clientId == clientId).firstOrNull;
    if (message == null) return;
    // Goes to the end: later messages may have arrived already.
    _set([...state.where((m) => m.clientId != clientId), message.copyWith()]);
    unawaited(_run());
  }

  Future<void> _run() async {
    if (_running) return;
    _running = true;
    try {
      while (ref.mounted) {
        final next = state.where((m) => m.errorCode == null).firstOrNull;
        // The connection wakes it up again.
        if (next == null || !ref.read(socketServiceProvider).isConnected) break;
        try {
          await _send(next);
          remove(next.clientId);
        } on ApiException catch (error) {
          if (error.code == ApiException.network) {
            await Future<void>.delayed(_pause);
          } else {
            _replace(next.copyWith(errorCode: error.code));
          }
        } on Exception {
          // The chosen picture is gone from the phone.
          _replace(next.copyWith(errorCode: ApiException.unknown));
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _send(OutMessage message) async {
    var mediaId = message.mediaId;
    if (message.filePath case final path? when mediaId == null) {
      final bytes = await XFile(path).readAsBytes();
      mediaId = await ref.read(authApiProvider).uploadImage(bytes);
      if (!ref.mounted) return;
      _replace(message.copyWith(mediaId: mediaId));
    }
    final reply = await ref.read(socketServiceProvider).request('message:send', {
      'profileId': message.profileId,
      'to': message.to,
      'clientId': message.clientId,
      'type': message.kind.code,
      'body': ?message.body,
      'refId': ?message.refId,
      'mediaId': ?mediaId,
    });
    if (!ref.mounted) return;
    ref.read(sentMessagesProvider.notifier).add((
      to: message.to,
      message: ChatMessage.fromJson(Map.from(reply! as Map)),
    ));
  }
}

typedef SentMessage = ({String to, ChatMessage message});

/// The last message that was delivered. An open chat takes it from here, in case the
/// event of the server comes later than the answer.
@Riverpod(keepAlive: true)
class SentMessages extends _$SentMessages {
  @override
  SentMessage? build() => null;

  void add(SentMessage sent) => state = sent;
}
