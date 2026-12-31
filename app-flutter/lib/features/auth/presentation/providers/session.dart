import 'dart:async';
import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_storage.dart';
import '../../../core/services/dio_client.dart';
import '../../../core/services/logout_tasks.dart';
import '../../../core/services/tokens.dart';
import '../../data/auth_api.dart';
import '../../data/models.dart';

part 'session.g.dart';

sealed class SessionState {
  const SessionState();
}

class SignedOut extends SessionState {
  const SignedOut({required this.welcomed, this.draft, this.reason});

  /// The first page with "Let's go" was seen.
  final bool welcomed;
  final AuthDraft? draft;

  /// Error code when the server ended the login.
  final String? reason;
}

class SignedIn extends SessionState {
  const SignedIn(this.me);

  final Me me;
}

Duration? _noRetry(int count, Object error) => null;

/// Who uses the app and which step comes next. The router follows this state, and
/// everything in it is saved, so a restart continues at the same step.
@Riverpod(keepAlive: true, retry: _noRetry)
class Session extends _$Session {
  static const _welcomedKey = 'welcomed';
  static const _draftKey = 'auth_draft';
  static const _meKey = 'me';

  /// Profiles opened from the search page.
  static const recentKey = 'recent_profiles';

  /// Messages that were not sent yet.
  static const outboxKey = 'outbox';

  /// Reason of a logout that the user asked for.
  static const deletionRequested = 'DELETION_REQUESTED';
  static const _draftLifetime = Duration(hours: 24);

  AppStorage get _storage => ref.read(appStorageProvider);
  AuthApi get _api => ref.read(authApiProvider);
  Tokens get _tokens => ref.read(tokensProvider);

  @override
  Future<SessionState> build() async {
    final subscription = _tokens.ended.listen(_onEnded);
    ref.onDispose(() => unawaited(subscription.cancel()));

    await _tokens.load();
    if (!_tokens.exist) return _signedOut();

    final saved = await _storage.read(_meKey);
    if (saved != null) {
      // Opens at once, also without network, and updates in the background.
      Timer.run(refresh);
      return SignedIn(_read(jsonDecode(saved) as Json));
    }
    try {
      return SignedIn(await _loadMe());
    } on ApiException catch (error) {
      if (_tokens.exist) rethrow;
      return _signedOut(reason: error.code);
    }
  }

  Future<SignedOut> _signedOut({String? reason}) async {
    final welcomed = await _storage.read(_welcomedKey) != null;
    final saved = await _storage.read(_draftKey);
    var draft = saved == null ? null : AuthDraft.fromJson(jsonDecode(saved) as Json);
    if (draft != null && DateTime.now().difference(draft.startedAt) > _draftLifetime) {
      await _storage.write(_draftKey, null);
      draft = null;
    }
    return SignedOut(welcomed: welcomed, draft: draft, reason: reason);
  }

  Future<Me> _loadMe() async => _saveMe(await _api.me());

  Future<Me> _saveMe(Json json) async {
    await _storage.write(_meKey, jsonEncode(json));
    return _read(json);
  }

  Me _read(Json json) {
    final me = Me.fromJson(json);
    ref.read(actingProfileProvider).id = me.active?.id;
    return me;
  }

  Future<void> _forgetUser() async {
    ref.read(actingProfileProvider).id = null;
    await _storage.write(_meKey, null);
    await _storage.write(recentKey, null);
    await _storage.write(outboxKey, null);
    for (final forget in ref.read(logoutTasksProvider).forget) {
      forget();
    }
  }

  Future<void> _onEnded(String code) async {
    await _forgetUser();
    if (state.hasValue) state = AsyncData(await _signedOut(reason: code));
  }

  /// Reads the owner again. A failure keeps the saved copy; a dead login signs out.
  Future<void> refresh() async {
    if (state.value is! SignedIn) return;
    try {
      final me = await _loadMe();
      if (ref.mounted && state.value is SignedIn) state = AsyncData(SignedIn(me));
    } on ApiException {
      // Offline, or signed out through [Tokens.ended].
    }
  }

  Future<void> welcomed() async {
    await _storage.write(_welcomedKey, '1');
    state = AsyncData(await _signedOut());
  }

  Future<void> _setDraft(AuthDraft? draft) async {
    await _storage.write(_draftKey, draft == null ? null : jsonEncode(draft.toJson()));
    state = AsyncData(SignedOut(welcomed: true, draft: draft));
  }

  Future<void> sendCode(CodeFlow flow, String email) async {
    var wait = 0;
    try {
      wait = await _api.sendCode(flow, email);
    } on ApiException catch (error) {
      // A code was sent less than a minute ago and still works.
      final details = error.details;
      if (error.code != ApiException.resendTooSoon || details is! Map) rethrow;
      wait = details['retryAfterSeconds'] as int;
    }
    final now = DateTime.now();
    await _setDraft(
      AuthDraft(
        flow: flow,
        email: email,
        resendAt: now.add(Duration(seconds: wait)),
        startedAt: now,
      ),
    );
  }

  AuthDraft get _draft => (state.requireValue as SignedOut).draft!;

  Future<void> checkCode(String code) async {
    final draft = _draft;
    final token = await _api.checkCode(draft.flow, draft.email, code);
    await _setDraft(draft.withToken(token));
  }

  /// Ends sign-up (logged in) or a reset (the user logs in with the new password).
  Future<void> setPassword(String password) async {
    final draft = _draft;
    try {
      if (draft.flow == CodeFlow.signUp) {
        await _start(await _api.createAccount(draft.token!, password));
      } else {
        await _api.resetPassword(draft.token!, password);
        await _setDraft(null);
      }
    } on ApiException catch (error) {
      if (error.code == ApiException.stepExpired || error.code == ApiException.emailTaken) {
        await _storage.write(_draftKey, null);
        state = AsyncData(SignedOut(welcomed: true, reason: error.code));
      }
      rethrow;
    }
  }

  Future<void> logIn(String email, String password) async =>
      _start(await _api.logIn(email, password));

  Future<void> googleLogin(String idToken) async => _start(await _api.googleLogin(idToken));

  Future<void> _start(Json tokens) async {
    await _tokens.save(tokens);
    await _storage.write(_draftKey, null);
    // The login is done here, so a failure shows on the splash page with "Try again".
    state = await AsyncValue.guard(() async => SignedIn(await _loadMe()));
  }

  Future<void> saveOwner(Json owner) async {
    state = AsyncData(SignedIn(await _saveMe(await _api.saveOwner(owner))));
  }

  Future<void> addPet(Json pet) async {
    await _api.addPet(pet);
    // As in [_start]: sending the form again would add the pet twice.
    state = await AsyncValue.guard(() async => SignedIn(await _loadMe()));
  }

  /// Adds a pet or page and acts as it from now on.
  Future<void> addProfile(Json profile, {required bool isPage}) async {
    final known = {for (final p in _me.profiles) p.id};
    isPage ? await _api.addPage(profile) : await _api.addPet(profile);
    final me = await _loadMe();
    final added = me.profiles.where((p) => !known.contains(p.id)).firstOrNull;
    state = AsyncData(SignedIn(me));
    if (added != null) await switchTo(added.id);
  }

  Future<void> editProfile(String id, Json changes) async {
    await _api.editProfile(id, changes);
    state = AsyncData(SignedIn(await _loadMe()));
  }

  Future<void> switchTo(String profileId) async {
    state = AsyncData(SignedIn(await _saveMe(await _api.activate(profileId))));
  }

  Me get _me => (state.requireValue as SignedIn).me;

  Future<void> requestDeletion(String? password) async {
    await _api.requestDeletion(password);
    await logOut(reason: deletionRequested);
  }

  Future<void> cancelDeletion() async {
    state = AsyncData(SignedIn(await _saveMe(await _api.cancelDeletion())));
  }

  Future<void> logOut({String? reason}) async {
    // Not longer than a moment: without network the logout must still work.
    await Future.wait([
      for (final task in ref.read(logoutTasksProvider).before) task(),
    ]).timeout(const Duration(seconds: 3), onTimeout: () => const []);
    await _forgetUser();
    final done = _tokens.logOut();
    state = AsyncData(await _signedOut(reason: reason));
    await done;
  }
}

/// The logged-in owner, or null.
@riverpod
Me? me(Ref ref) => switch (ref.watch(sessionProvider).value) {
  SignedIn(:final me) => me,
  _ => null,
};

/// Id of the acting profile. Whatever depends on who acts watches this and loads again.
@riverpod
String? activeProfileId(Ref ref) => ref.watch(meProvider)?.active?.id;
