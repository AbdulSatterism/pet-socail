import 'package:flutter/foundation.dart';

/// Values given at build time with `--dart-define`.
abstract final class Env {
  static const _apiUrl = String.fromEnvironment('API_URL');

  /// OAuth client id of type "Web". Empty hides the Google button.
  static const googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  /// Values of the Firebase project, from its settings page. All empty: no push.
  static const firebaseProject = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const firebaseSender = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const firebaseAndroidApp = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const firebaseIosApp = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');

  /// Files from the API may have an address without a host.
  static String resolve(String url) => Uri.parse(apiUrl).resolve(url).toString();

  static String? resolveOrNull(String? url) => url == null ? null : resolve(url);

  /// Base address of the API, without a slash at the end.
  ///
  /// Debug builds fall back to the computer that runs the emulator. A real phone
  /// needs `--dart-define=API_URL=http://<computer-ip>:4000`.
  static String get apiUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    if (kReleaseMode) throw StateError('Build with --dart-define=API_URL=...');
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:4000'
        : 'http://localhost:4000';
  }
}
