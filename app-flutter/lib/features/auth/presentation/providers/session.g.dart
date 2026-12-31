// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Who uses the app and which step comes next. The router follows this state, and
/// everything in it is saved, so a restart continues at the same step.

@ProviderFor(Session)
final sessionProvider = SessionProvider._();

/// Who uses the app and which step comes next. The router follows this state, and
/// everything in it is saved, so a restart continues at the same step.
final class SessionProvider
    extends $AsyncNotifierProvider<Session, SessionState> {
  /// Who uses the app and which step comes next. The router follows this state, and
  /// everything in it is saved, so a restart continues at the same step.
  SessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'sessionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionHash();

  @$internal
  @override
  Session create() => Session();
}

String _$sessionHash() => r'20d189650a76aeb15992efb42f5c6199c053fc38';

/// Who uses the app and which step comes next. The router follows this state, and
/// everything in it is saved, so a restart continues at the same step.

abstract class _$Session extends $AsyncNotifier<SessionState> {
  FutureOr<SessionState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SessionState>, SessionState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SessionState>, SessionState>,
              AsyncValue<SessionState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The logged-in owner, or null.

@ProviderFor(me)
final meProvider = MeProvider._();

/// The logged-in owner, or null.

final class MeProvider extends $FunctionalProvider<Me?, Me?, Me?>
    with $Provider<Me?> {
  /// The logged-in owner, or null.
  MeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'meProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$meHash();

  @$internal
  @override
  $ProviderElement<Me?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Me? create(Ref ref) {
    return me(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Me? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Me?>(value),
    );
  }
}

String _$meHash() => r'85431a1fec6497561a4eb4e5ddc337ad755adae1';

/// Id of the acting profile. Whatever depends on who acts watches this and loads again.

@ProviderFor(activeProfileId)
final activeProfileIdProvider = ActiveProfileIdProvider._();

/// Id of the acting profile. Whatever depends on who acts watches this and loads again.

final class ActiveProfileIdProvider
    extends $FunctionalProvider<String?, String?, String?>
    with $Provider<String?> {
  /// Id of the acting profile. Whatever depends on who acts watches this and loads again.
  ActiveProfileIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeProfileIdProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeProfileIdHash();

  @$internal
  @override
  $ProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  String? create(Ref ref) {
    return activeProfileId(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$activeProfileIdHash() => r'21383120f170629a01b5d41de0ed738ed66f0c97';
