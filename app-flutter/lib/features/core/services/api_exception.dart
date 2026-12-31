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

  static const invalidCredentials = 'INVALID_CREDENTIALS';
  static const suspended = 'ACCOUNT_SUSPENDED';
  static const banned = 'ACCOUNT_BANNED';
  static const unauthenticated = 'UNAUTHENTICATED';
  static const codeInvalid = 'CODE_INVALID';
  static const codeExpired = 'CODE_EXPIRED';
  static const stepExpired = 'STEP_EXPIRED';
  static const emailTaken = 'EMAIL_TAKEN';
  static const resendTooSoon = 'RESEND_TOO_SOON';

  /// The server could not read an uploaded picture.
  static const pictureRefused = 'PICTURE_REFUSED';

  final String code;
  final int? status;
  final Object? details;

  @override
  String toString() => 'ApiException($code, $status)';
}

String apiErrorText(AppLocalizations l10n, Object error) =>
    switch (error is ApiException ? error.code : ApiException.unknown) {
      ApiException.network => l10n.errorNetwork,
      ApiException.rateLimited || ApiException.resendTooSoon => l10n.errorRateLimited,
      ApiException.invalidCredentials => l10n.errorInvalidCredentials,
      ApiException.suspended => l10n.errorSuspended,
      ApiException.banned => l10n.errorBanned,
      ApiException.unauthenticated => l10n.errorLoginAgain,
      ApiException.codeInvalid => l10n.errorCodeInvalid,
      ApiException.codeExpired => l10n.errorCodeExpired,
      ApiException.stepExpired => l10n.errorStepExpired,
      ApiException.emailTaken => l10n.errorEmailTaken,
      'PET_LIMIT' => l10n.errorPetLimit,
      'PAGE_LIMIT' => l10n.errorPageLimit,
      'CANNOT_MESSAGE' => l10n.errorCannotMessage,
      'REQUEST_PENDING' => l10n.errorRequestPending,
      'COMMENTS_LOCKED' => l10n.errorCommentsLocked,
      'MEDIA_NOT_READY' || ApiException.pictureRefused => l10n.errorPicture,
      'NOT_FOUND' => l10n.errorNotFound,
      'PROFILE_HIDDEN' => l10n.errorProfileHidden,
      'PASSWORD_WRONG' => l10n.errorPasswordWrong,
      'VALIDATION_ERROR' => l10n.errorValidation,
      'GOOGLE_TOKEN_INVALID' || 'GOOGLE_EMAIL_UNVERIFIED' || 'GOOGLE_LOGIN_OFF' => l10n.errorGoogle,
      _ => l10n.errorUnknown,
    };
