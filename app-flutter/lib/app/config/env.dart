import 'package:flutter/foundation.dart';

/// Values given at build time with `--dart-define`.
abstract final class Env {
  static const _apiUrl = String.fromEnvironment('API_URL');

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
