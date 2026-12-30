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

String _$sessionHash() => r'7dd1b8b7528050a0a437a5649fe7df3bc5573677';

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
