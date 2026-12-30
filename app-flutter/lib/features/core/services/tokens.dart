import 'dart:async';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/config/env.dart';
import 'api_exception.dart';
import 'app_storage.dart';

part 'tokens.g.dart';

BaseOptions apiOptions() => BaseOptions(
  baseUrl: '${Env.apiUrl}/api/v1',
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
);

/// The tokens of this login. A refresh token works once, so only this class renews it.
class Tokens {
  Tokens(this._storage, this._dio);

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  final AppStorage _storage;

  /// A client without the token interceptor.
  final Dio _dio;
  final _ended = StreamController<String>.broadcast();

  String? _access;
  String? _refresh;
  Future<String>? _renewing;

  String? get access => _access;
  bool get exist => _refresh != null;

  /// The server ended this login. The event is the error code.
  Stream<String> get ended => _ended.stream;

  Future<void> load() async {
    _access = await _storage.read(_accessKey);
    _refresh = await _storage.read(_refreshKey);
  }

  Future<void> save(Map<String, dynamic> json) async {
    _access = json['accessToken'] as String;
    _refresh = json['refreshToken'] as String;
    // The refresh token first: without it the login would be lost.
    await _storage.write(_refreshKey, _refresh);
    await _storage.write(_accessKey, _access);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    await _storage.write(_refreshKey, null);
    await _storage.write(_accessKey, null);
  }

  Future<void> end(String code) async {
    if (!exist) return;
    await clear();
    if (!_ended.isClosed) _ended.add(code);
  }

  /// Tells the server to end this login. Works offline too: then only this phone forgets it.
  Future<void> logOut() async {
    final refresh = _refresh;
    await clear();
    if (refresh == null) return;
    try {
      await _dio.post<void>('/auth/logout', data: {'refreshToken': refresh});
    } on DioException {
      // Nothing more to do; the token ends by itself.
    }
  }

  /// Returns a new access token. Calls at the same time share one request.
  Future<String> renew() => _renewing ??= _renew().whenComplete(() => _renewing = null);

  Future<String> _renew() async {
    final refresh = _refresh;
    if (refresh == null) throw const ApiException(ApiException.unauthenticated, status: 401);
    try {
      final reply = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refresh},
      );
      // The user may have logged out meanwhile.
      if (_refresh != refresh) {
        throw const ApiException(ApiException.unauthenticated, status: 401);
      }
      await save(reply.data!['data'] as Map<String, dynamic>);
      return _access!;
    } on DioException catch (error) {
      final failure = ApiException.fromDio(error);
      if (failure.status == 401 || failure.status == 403) await end(failure.code);
      throw failure;
    }
  }

  void dispose() {
    _dio.close();
    unawaited(_ended.close());
  }
}

@Riverpod(keepAlive: true)
Tokens tokens(Ref ref) {
  final tokens = Tokens(ref.watch(appStorageProvider), Dio(apiOptions()));
  ref.onDispose(tokens.dispose);
  return tokens;
}
