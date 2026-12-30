import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_storage.g.dart';

/// Small values that survive a restart, kept in the phone's secure storage.
abstract interface class AppStorage {
  Future<String?> read(String key);

  /// Null deletes the value.
  Future<void> write(String key, String? value);
}

class _SecureAppStorage implements AppStorage {
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) => _storage.write(key: key, value: value);
}

@Riverpod(keepAlive: true)
AppStorage appStorage(Ref ref) => _SecureAppStorage();
