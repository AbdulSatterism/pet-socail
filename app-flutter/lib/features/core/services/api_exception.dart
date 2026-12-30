import 'package:dio/dio.dart';

import '../../../l10n/app_localizations.dart';

/// A failed request. Screens switch on [code], never on text from the server.
class ApiException implements Exception {
  const ApiException(this.code, {this.status, this.details});

  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    if (response == null) return const ApiException(network);
    final body = response.data;
    final inner = body is Map ? body['error'] : null;
    return ApiException(
      inner is Map && inner['code'] is String ? inner['code'] as String : unknown,
      status: response.statusCode,
      details: inner is Map ? inner['details'] : null,
    );
  }

  static const network = 'NETWORK';
  static const unknown = 'UNKNOWN';
  static const rateLimited = 'RATE_LIMITED';

  final String code;
  final int? status;
  final Object? details;

  @override
  String toString() => 'ApiException($code, $status)';
}

String apiErrorText(AppLocalizations l10n, Object error) =>
    switch (error is ApiException ? error.code : ApiException.unknown) {
      ApiException.network => l10n.errorNetwork,
      ApiException.rateLimited => l10n.errorRateLimited,
      _ => l10n.errorUnknown,
    };
