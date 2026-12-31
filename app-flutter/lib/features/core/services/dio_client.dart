import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/config/env.dart';
import 'api_exception.dart';
import 'tokens.dart';

part 'dio_client.g.dart';

/// Talks to the API. Returns the `data` part of the answer and throws [ApiException].
class DioClient {
  DioClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  /// [actingAs] keeps the profile that started a long upload, whoever acts now.
  Future<T> post<T>(String path, {Object? body, String? actingAs}) => _send(
    () => _dio.post<dynamic>(
      path,
      data: body,
      options: Options(headers: {TokenInterceptor.profileHeader: ?actingAs}),
    ),
  );

  Future<T> patch<T>(String path, {Object? body}) =>
      _send(() => _dio.patch<dynamic>(path, data: body));

  Future<T> put<T>(String path, {Object? body}) => _send(() => _dio.put<dynamic>(path, data: body));

  Future<T> delete<T>(String path) => _send(() => _dio.delete<dynamic>(path));

  /// One page of a list, with the cursor of the next one.
  Future<PageOf<Map<String, dynamic>>> getPage(String path, {String? cursor}) async {
    String? next;
    final items = await _send<List<dynamic>>(() async {
      final response = await _dio.get<dynamic>(path, queryParameters: {'cursor': ?cursor});
      if (response.data case {'meta': {'nextCursor': final String value}}) next = value;
      return response;
    });
    return PageOf(items.cast<Map<String, dynamic>>(), next);
  }

  /// Sends a file to an address from the server, which may be a storage service.
  Future<void> upload(String url, Uint8List bytes) => _send<void>(
    () => _dio.put<dynamic>(
      Env.resolve(url),
      data: bytes,
      options: Options(
        contentType: 'application/octet-stream',
        sendTimeout: const Duration(minutes: 2),
        extra: {TokenInterceptor.skip: true},
      ),
    ),
  );

  /// Streams a large file (a reel video) so it never sits whole in memory, and reports
  /// progress from 0 to 1.
  Future<void> uploadStream(
    String url,
    Stream<List<int>> data,
    int length, {
    void Function(double progress)? onProgress,
  }) => _send<void>(
    () => _dio.put<dynamic>(
      Env.resolve(url),
      data: data,
      onSendProgress: (sent, total) =>
          onProgress?.call(total > 0 ? sent / total : sent / length),
      options: Options(
        contentType: 'application/octet-stream',
        headers: {'content-length': length},
        sendTimeout: const Duration(minutes: 5),
        extra: {TokenInterceptor.skip: true},
      ),
    ),
  );

  Future<T> _send<T>(Future<Response<dynamic>> Function() request) async {
    final Response<dynamic> response;
    try {
      response = await request();
    } on DioException catch (error) {
      if (error.error case final ApiException inner) throw inner;
      throw ApiException.fromDio(error);
    }
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    if (data is! T) throw ApiException(ApiException.unknown, status: response.statusCode);
    return data;
  }
}

class PageOf<T> {
  const PageOf(this.items, this.nextCursor);

  final List<T> items;
  final String? nextCursor;
}

/// The profile that acts. Sent with every request; the server checks that it is ours.
class ActingProfile {
  String? id;
}

@Riverpod(keepAlive: true)
ActingProfile actingProfile(Ref ref) => ActingProfile();

/// Adds the access token and the acting profile. After a 401 it renews the token once and sends again.
class TokenInterceptor extends Interceptor {
  TokenInterceptor(this._tokens, this._acting, this._dio);

  static const skip = 'skipToken';
  static const _retried = 'retried';
  static const _header = 'Authorization';
  static const profileHeader = 'X-Profile-Id';

  final Tokens _tokens;
  final ActingProfile _acting;
  final Dio _dio;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_tokens.access case final access? when options.extra[skip] != true) {
      options.headers[_header] = 'Bearer $access';
      if (_acting.id case final id?) options.headers.putIfAbsent(profileHeader, () => id);
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final sent = options.headers[_header];
    if (sent == null) return handler.next(err);

    final failure = ApiException.fromDio(err);
    if (failure.code == ApiException.suspended || failure.code == ApiException.banned) {
      await _tokens.end(failure.code);
      return handler.next(err);
    }
    if (failure.status != 401 || options.extra[_retried] == true) return handler.next(err);

    try {
      final current = _tokens.access;
      // Another request may have renewed it already.
      if (current == null || sent == 'Bearer $current') await _tokens.renew();
      options.extra[_retried] = true;
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on ApiException catch (error) {
      handler.next(err.copyWith(error: error));
    } on DioException catch (error) {
      handler.next(error);
    }
  }
}

@Riverpod(keepAlive: true)
DioClient dioClient(Ref ref) {
  final dio = Dio(apiOptions());
  dio.interceptors.add(
    TokenInterceptor(ref.watch(tokensProvider), ref.watch(actingProfileProvider), dio),
  );
  ref.onDispose(dio.close);
  return DioClient(dio);
}
