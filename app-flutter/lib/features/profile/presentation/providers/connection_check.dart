import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/dio_client.dart';
import '../../../core/services/socket_service.dart';

part 'connection_check.g.dart';

/// Sends a job to the server and measures how long the live answer takes.
/// The value is null before the first run. A missing answer is a [TimeoutException].
@riverpod
class ConnectionCheck extends _$ConnectionCheck {
  static const _limit = Duration(seconds: 10);

  @override
  FutureOr<Duration?> build() => null;

  Future<void> run() async {
    final socket = ref.read(socketServiceProvider);
    final client = ref.read(dioClientProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _measure(client, socket));
    if (ref.mounted) state = result;
  }

  Future<Duration?> _measure(DioClient client, SocketService socket) async {
    final watch = Stopwatch()..start();
    // Listen before asking: the answer can arrive before the HTTP reply.
    final seen = <String>{};
    final answered = Completer<void>();
    String? wanted;
    final subscription = socket.pongs.listen((id) {
      seen.add(id);
      if (id == wanted && !answered.isCompleted) answered.complete();
    });
    try {
      final reply = await client.post<Map<String, dynamic>>('/dev/ping');
      wanted = reply['requestId'] as String;
      if (!seen.contains(wanted)) await answered.future.timeout(_limit);
      return watch.elapsed;
    } finally {
      unawaited(subscription.cancel());
    }
  }
}
