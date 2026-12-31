import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../app/config/env.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/dio_client.dart';
import '../../../core/services/logout_tasks.dart';
import 'notifications.dart';

part 'push.g.dart';

/// The phone's side of push. Tests replace it.
abstract interface class PushSource {
  /// False without a Firebase project; nothing else is called then.
  bool get isReady;

  /// Asks for permission and registers this phone. The id then comes through [ids].
  Future<void> register();

  /// The address of this phone. It can change later.
  Stream<String> get ids;

  /// The push that started the app, and every later one that was tapped.
  Stream<Map<String, dynamic>> get opened;
}

class _FirebasePush implements PushSource {
  @override
  bool get isReady =>
      Env.firebaseProject.isNotEmpty && Env.firebaseSender.isNotEmpty && _appId.isNotEmpty;

  String get _appId => defaultTargetPlatform == TargetPlatform.iOS
      ? Env.firebaseIosApp
      : Env.firebaseAndroidApp;

  Future<FirebaseMessaging>? _starting;
  Future<FirebaseMessaging> _start() => _starting ??= () async {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: Env.firebaseApiKey,
        appId: _appId,
        messagingSenderId: Env.firebaseSender,
        projectId: Env.firebaseProject,
      ),
    );
    return FirebaseMessaging.instance;
  }();

  @override
  Future<void> register() async {
    final messaging = await _start();
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.denied) await messaging.register();
  }

  @override
  Stream<String> get ids async* {
    yield* (await _start()).onRegistered;
  }

  @override
  Stream<Map<String, dynamic>> get opened async* {
    final first = await (await _start()).getInitialMessage();
    if (first != null) yield first.data;
    yield* FirebaseMessaging.onMessageOpenedApp.map((message) => message.data);
  }
}

@Riverpod(keepAlive: true)
PushSource pushSource(Ref ref) => _FirebasePush();

/// Registers this phone while a user is logged in, and opens what was tapped.
@Riverpod(keepAlive: true)
class PushRegistration extends _$PushRegistration {
  String? _token;

  @override
  void build() {
    final source = ref.watch(pushSourceProvider);
    final done = ref.watch(meProvider.select((me) => me?.active != null));
    if (!source.isReady || !done) return;
    final tasks = ref.watch(logoutTasksProvider).before..add(_forget);
    final subscriptions = [
      source.ids.listen(_register, onError: _ignore),
      source.opened.listen((data) {
        String? value(String key) => switch (data[key]) {
          final String text when text.isNotEmpty => text,
          _ => null,
        };
        ref.read(openTargetProvider)((
          type: value('type'),
          profileId: value('profileId'),
          entityType: value('entityType'),
          entityId: value('entityId'),
        ));
      }, onError: _ignore),
    ];
    ref.onDispose(() {
      tasks.remove(_forget);
      for (final subscription in subscriptions) {
        unawaited(subscription.cancel());
      }
    });
    unawaited(source.register().catchError(_ignore));
  }

  // A phone without Google services has no push; the app works all the same.
  void _ignore(Object error) => debugPrint('Push is not available: $error');

  Future<void> _register(String token) async {
    _token = token;
    final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
    try {
      await ref
          .read(dioClientProvider)
          .put<void>('/me/devices', body: {'token': token, 'platform': platform});
    } on ApiException {
      // The next start tries again.
    }
  }

  /// Before a logout, while the login still works.
  Future<void> _forget() async {
    final token = _token;
    _token = null;
    if (token == null) return;
    try {
      await ref.read(dioClientProvider).post<void>('/me/devices/remove', body: {'token': token});
    } on ApiException {
      // The server drops the token when it stops working.
    }
  }
}
