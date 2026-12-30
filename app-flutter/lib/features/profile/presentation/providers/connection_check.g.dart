// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'connection_check.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Sends a job to the server and measures how long the live answer takes.
/// The value is null before the first run. A missing answer is a [TimeoutException].

@ProviderFor(ConnectionCheck)
final connectionCheckProvider = ConnectionCheckProvider._();

/// Sends a job to the server and measures how long the live answer takes.
/// The value is null before the first run. A missing answer is a [TimeoutException].
final class ConnectionCheckProvider
    extends $AsyncNotifierProvider<ConnectionCheck, Duration?> {
  /// Sends a job to the server and measures how long the live answer takes.
  /// The value is null before the first run. A missing answer is a [TimeoutException].
  ConnectionCheckProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'connectionCheckProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$connectionCheckHash();

  @$internal
  @override
  ConnectionCheck create() => ConnectionCheck();
}

String _$connectionCheckHash() => r'f0f57f5eee55e1deb29e3edcc129d8a67077564e';

/// Sends a job to the server and measures how long the live answer takes.
/// The value is null before the first run. A missing answer is a [TimeoutException].

abstract class _$ConnectionCheck extends $AsyncNotifier<Duration?> {
  FutureOr<Duration?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Duration?>, Duration?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Duration?>, Duration?>,
              AsyncValue<Duration?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
