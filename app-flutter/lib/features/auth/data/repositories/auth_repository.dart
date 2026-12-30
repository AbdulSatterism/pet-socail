import 'package:dio/dio.dart';

import '../../../../app/config/api_class.dart';
import '../../../core/services/dio_client.dart';

class AuthRepository {
  late DioClient dioClient;

  final String _baseUrl = "https://skate-api.fabienkeller.com";

  AuthRepository() {
    var dio = Dio();
    dioClient = DioClient(_baseUrl, dio);
  }

  @override
  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    try {
      final response = await dioClient.post(
        ApiService.registerEndpoint,
        data: {
          "first_name": firstName,
          "last_name": lastName,
          "email": email,
          "password": password,
          "password_confirm": confirmPassword,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception('Registration failed');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(e.response?.data['message'] ?? 'Registration failed');
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }

  @override
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await dioClient.post(
        ApiService.loginEndpoint,
        data: {"email": email, "password": password},
      );

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception('Login failed');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(e.response?.data['message'] ?? 'Invalid credentials');
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }

  @override
  Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    try {
      final response = await dioClient.post(
        ApiService.verifyUserAccount,
        data: {"email": email, "otp": otp, "purpose": "email_verification"},
      );

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        throw Exception('OTP verification failed');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(e.response?.data['message'] ?? 'Invalid OTP');
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }

  @override
  Future<void> resendOtp({required String email}) async {
    try {
      final response = await dioClient.post(
        ApiService.resendOtpEndpoint,
        data: {"email": email},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to resend OTP');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(e.response?.data['message'] ?? 'Failed to resend OTP');
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    try {
      final response = await dioClient.post(
        ApiService.requestPasswordResetEndpoint,
        data: {"email": email},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to send reset code');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(
          e.response?.data['message'] ?? 'Failed to send reset code',
        );
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final response = await dioClient.post(
        ApiService.resetPasswordEndpoint,
        data: {"email": email, "otp": otp, "new_password": newPassword},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to reset password');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(
          e.response?.data['message'] ?? 'Failed to reset password',
        );
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      final response = await dioClient.post(
        ApiService.changePasswordEndpoint,
        data: {
          "old_password": oldPassword,
          "new_password": newPassword,
          "confirm_password": confirmPassword,
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to change password');
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(
          e.response?.data['message'] ?? 'Failed to change password',
        );
      } else {
        throw Exception('Network error occurred');
      }
    } catch (e) {
      throw Exception('An unexpected error occurred');
    }
  }
}
