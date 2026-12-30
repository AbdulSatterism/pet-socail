import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../app/config/env.dart';

part 'socket_service.g.dart';

/// One live connection to the server. It reconnects by itself.
class SocketService {
  SocketService(String url)
    : _socket = io.io(
        url,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableForceNew()
            .disableAutoConnect()
            .build(),
      ) {
    _socket
      ..onConnect((_) => _setConnected(true))
      ..onDisconnect((_) => _setConnected(false))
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
  bool _connected = false;

  /// Request ids answered by the worker.
  Stream<String> get pongs => _pongs.stream;

  /// The current state first, then every change.
  Stream<bool> get connection async* {
    yield _connected;
    yield* _connection.stream;
  }

  void _setConnected(bool value) {
    _connected = value;
    if (!_connection.isClosed) _connection.add(value);
  }

  void dispose() {
    _socket.dispose();
    unawaited(_pongs.close());
    unawaited(_connection.close());
  }
}

@riverpod
SocketService socketService(Ref ref) {
  final service = SocketService(Env.apiUrl);
  ref.onDispose(service.dispose);
  return service;
}

@riverpod
Stream<bool> socketConnected(Ref ref) => ref.watch(socketServiceProvider).connection;
