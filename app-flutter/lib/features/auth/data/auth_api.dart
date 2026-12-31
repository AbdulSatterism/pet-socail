import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/services/api_exception.dart';
import '../../core/services/dio_client.dart';
import 'models.dart';

part 'auth_api.g.dart';

/// Every call for sign-up, login and the first profiles.
class AuthApi {
  const AuthApi(this._client);

  final DioClient _client;

  /// Sends a code and returns the seconds until the next one may be asked for.
  Future<int> sendCode(CodeFlow flow, String email) async {
    final path = flow == CodeFlow.signUp ? '/auth/signup/start' : '/auth/password/forgot';
    final data = await _client.post<Json>(path, body: {'email': email});
    return data['resendAfterSeconds'] as int;
  }

  /// Returns the token for the password step.
  Future<String> checkCode(CodeFlow flow, String email, String code) async {
    final body = {'email': email, 'code': code};
    if (flow == CodeFlow.signUp) {
      return (await _client.post<Json>('/auth/signup/verify', body: body))['signupToken']
          as String;
    }
    return (await _client.post<Json>('/auth/password/verify', body: body))['resetToken']
        as String;
  }

  Future<Json> createAccount(String signupToken, String password) => _client.post(
    '/auth/signup/complete',
    body: {
      'signupToken': signupToken,
      'password': password,
      'ageConfirmed': true,
      'termsAccepted': true,
    },
  );

  Future<void> resetPassword(String resetToken, String password) => _client.post(
    '/auth/password/reset',
    body: {'resetToken': resetToken, 'password': password},
  );

  Future<Json> logIn(String email, String password) =>
      _client.post('/auth/login', body: {'email': email, 'password': password});

  Future<Json> googleLogin(String idToken) => _client.post(
    '/auth/google',
    body: {'idToken': idToken, 'ageConfirmed': true, 'termsAccepted': true},
  );

  Future<Json> me() => _client.get('/me');

  Future<Json> saveOwner(Json owner) => _client.patch('/me', body: owner);

  Future<void> addPet(Json pet) => _client.post<Json>('/me/pets', body: pet);

  Future<void> addPage(Json page) => _client.post<Json>('/me/pages', body: page);

  Future<void> editProfile(String id, Json changes) =>
      _client.patch<Json>('/me/profiles/$id', body: changes);

  Future<Json> activate(String profileId) =>
      _client.put('/me/active-profile', body: {'profileId': profileId});

  Future<void> requestDeletion(String? password) =>
      _client.post('/me/deletion', body: {'password': ?password});

  Future<Json> cancelDeletion() => _client.delete('/me/deletion');

  Future<List<Place>> cities() async => [
    for (final city in await _client.get<List<dynamic>>('/places/cities'))
      Place.fromJson(city as Json),
  ];

  /// Uploads a picture and waits until the server has processed it. Returns its id.
  Future<String> uploadImage(Uint8List bytes) async {
    final target = await _client.post<Json>(
      '/media/presign',
      body: {'type': 'IMAGE', 'sizeBytes': bytes.length},
    );
    final id = target['id'] as String;
    await _client.upload(target['uploadUrl'] as String, bytes);
    var media = await _client.post<Json>('/media/$id/complete');
    for (var i = 0; media['status'] == 'PROCESSING' && i < 60; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 750));
      media = await _client.get<Json>('/media/$id');
    }
    if (media['status'] == 'FAILED') throw const ApiException(ApiException.pictureRefused);
    if (media['status'] != 'READY') throw const ApiException(ApiException.network);
    return id;
  }
}

@Riverpod(keepAlive: true)
AuthApi authApi(Ref ref) => AuthApi(ref.watch(dioClientProvider));

@riverpod
Future<List<Place>> cities(Ref ref) => ref.watch(authApiProvider).cities();
