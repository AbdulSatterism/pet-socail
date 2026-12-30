import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../app/config/env.dart';
import 'api_exception.dart';
import 'tokens.dart';

part 'socket_service.g.dart';

/// One live connection to the server. It reconnects by itself.
class SocketService {
  SocketService(String url, Tokens tokens)
    : _socket = io.io(
        url,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableForceNew()
            .disableAutoConnect()
            // Called for every connection, so it always sends the newest token.
            .setAuthFn((send) => send({'token': tokens.access}))
            .build(),
      ) {
    _socket
      ..onConnect((_) => _setConnected(true))
      ..onDisconnect((reason) {
        _setConnected(false);
        // The server closed it, for example because the account was suspended.
        if (reason == 'io server disconnect' && !_kicked.isClosed) _kicked.add(null);
      })
      ..onConnectError((error) => _reconnect(error, tokens))
      ..on('system:pong', (data) {
        if (data is Map && data['requestId'] is String) {
          _pongs.add(data['requestId'] as String);
        }
      })
      ..connect();
  }

  final io.Socket _socket;
  final _pongs = StreamController<String>.broadcast();
  final _connection = StreamController<bool>.broadcast();
  final _kicked = StreamController<void>.broadcast();
  bool _connected = false;
  bool _renewed = false;

  /// Request ids answered by the worker.
  Stream<String> get pongs => _pongs.stream;

  /// The current state first, then every change.
  Stream<bool> get connection async* {
    yield _connected;
    yield* _connection.stream;
  }

  /// The server closed the connection. The login may have ended.
  Stream<void> get kicked => _kicked.stream;

  void connect() => _socket.connect();

  /// The library stops trying after a refused token, so this renews it once.
  Future<void> _reconnect(Object? error, Tokens tokens) async {
    if (!error.toString().contains(ApiException.unauthenticated) || _renewed) return;
    _renewed = true;
    try {
      await tokens.renew();
      if (!_connection.isClosed) _socket.connect();
    } on ApiException {
      // A dead login is reported by [Tokens]; without network the next start tries again.
    }
  }

  void _setConnected(bool value) {
    _connected = value;
    if (value) _renewed = false;
    if (!_connection.isClosed) _connection.add(value);
  }

  void dispose() {
    _socket.dispose();
    unawaited(_pongs.close());
    unawaited(_connection.close());
    unawaited(_kicked.close());
  }
}

@riverpod
SocketService socketService(Ref ref) {
  final service = SocketService(Env.apiUrl, ref.watch(tokensProvider));
  ref.onDispose(service.dispose);
  return service;
}

@riverpod
Stream<bool> socketConnected(Ref ref) => ref.watch(socketServiceProvider).connection;

/// Counts how often the server closed the connection.
@riverpod
Stream<int> socketKicked(Ref ref) async* {
  final service = ref.watch(socketServiceProvider);
  var count = 0;
  await for (final _ in service.kicked) {
    yield ++count;
    service.connect();
  }
}
