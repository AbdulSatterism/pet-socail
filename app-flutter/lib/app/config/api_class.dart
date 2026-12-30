class ApiService {
  static const String baseUrl = 'https://your-api-base-url.com';

  // Auth Endpoints
  static const String registerEndpoint = '/api/auth/register';
  static const String loginEndpoint = '/api/auth/login';
  static const String verifyUserAccount = '/api/auth/verify-otp';
  static const String resendOtpEndpoint = '/api/auth/resend-otp';
  static const String requestPasswordResetEndpoint =
      '/api/auth/forgot-password';
  static const String resetPasswordEndpoint = '/api/auth/reset-password';
  static const String changePasswordEndpoint = '/api/auth/change-password';
  static String stickerCategoryEndpoint = '/api/v1/studio-graph/categories/';

  static String showStickerEndpoint(String id) {
    return '/api/v1/studio-graph/sticker/?category__id=$id';
  }
}
