import 'dart:convert';
import 'dart:typed_data';

import 'package:barksocial/features/core/services/api_exception.dart';
import 'package:barksocial/features/core/services/dio_client.dart';
import 'package:barksocial/features/core/services/tokens.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Accepts only the newest token, like the real server.
class _Server implements HttpClientAdapter {
  int generation = 0;
  int refreshes = 0;
  final profiles = <Object?>[];
  String? refuse;
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (options.path == '/auth/refresh') {
      refreshes++;
      if (offline) throw DioException.connectionError(requestOptions: options, reason: 'off');
      if (refuse case final code?) {
        return _json(code == ApiException.suspended ? 403 : 401, {
          'error': {'code': code},
        });
      }
      if ((options.data as Map)['refreshToken'] != 'r$generation') {
        return _json(401, {
          'error': {'code': ApiException.unauthenticated},
        });
      }
      generation++;
      return _json(200, {
        'data': {'accessToken': 'a$generation', 'refreshToken': 'r$generation'},
      });
    }
    if (options.headers['Authorization'] != 'Bearer a$generation' || generation == 0) {
      return _json(401, {
        'error': {'code': ApiException.unauthenticated},
      });
    }
    profiles.add(options.headers['X-Profile-Id']);
    return _json(200, {'data': 'ok'});
  }

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Server server;
  late MemoryStorage storage;
  late Tokens tokens;
  late DioClient client;

  setUp(() async {
    server = _Server();
    storage = MemoryStorage({'access_token': 'a0', 'refresh_token': 'r0'});
    tokens = Tokens(storage, Dio(apiOptions())..httpClientAdapter = server);
    await tokens.load();
    final dio = Dio(apiOptions())..httpClientAdapter = server;
    dio.interceptors.add(TokenInterceptor(tokens, ActingProfile()..id = 'p1', dio));
    client = DioClient(dio);
  });

  test('many requests with an old token renew it once and all succeed', () async {
    final answers = await Future.wait([for (var i = 0; i < 5; i++) client.get<String>('/x')]);
    expect(answers, everyElement('ok'));
    expect(server.refreshes, 1);
    expect(server.profiles, everyElement('p1'));
    expect(storage.values, {'access_token': 'a1', 'refresh_token': 'r1'});
  });

  test('a refused refresh ends the login with its reason', () async {
    server.refuse = ApiException.suspended;
    final ended = tokens.ended.first;
    await expectLater(
      client.get<String>('/x'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiException.suspended)),
    );
    expect(await ended, ApiException.suspended);
    expect(storage.values, isEmpty);
  });

  test('no network keeps the login', () async {
    server.offline = true;
    await expectLater(
      client.get<String>('/x'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiException.network)),
    );
    expect(tokens.exist, isTrue);
  });

  test('a logout during a renewal is not undone', () async {
    final renewal = expectLater(tokens.renew(), throwsA(isA<ApiException>()));
    await tokens.clear();
    await renewal;
    expect(storage.values, isEmpty);
  });
}
