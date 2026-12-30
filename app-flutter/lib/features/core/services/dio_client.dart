import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/config/env.dart';
import 'api_exception.dart';

part 'dio_client.g.dart';

/// Talks to the API. Returns the `data` part of the answer and throws [ApiException].
class DioClient {
  DioClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<T> post<T>(String path, {Object? body}) =>
      _send(() => _dio.post<dynamic>(path, data: body));

  Future<T> _send<T>(Future<Response<dynamic>> Function() request) async {
    final Response<dynamic> response;
    try {
      response = await request();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    if (data is! T) throw ApiException(ApiException.unknown, status: response.statusCode);
    return data;
  }
}

@Riverpod(keepAlive: true)
DioClient dioClient(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: '${Env.apiUrl}/api/v1',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  ref.onDispose(dio.close);
  return DioClient(dio);
}
