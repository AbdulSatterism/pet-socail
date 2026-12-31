// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'logout_tasks.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(logoutTasks)
final logoutTasksProvider = LogoutTasksProvider._();

final class LogoutTasksProvider
    extends $FunctionalProvider<LogoutTasks, LogoutTasks, LogoutTasks>
    with $Provider<LogoutTasks> {
  LogoutTasksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'logoutTasksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$logoutTasksHash();

  @$internal
  @override
  $ProviderElement<LogoutTasks> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LogoutTasks create(Ref ref) {
    return logoutTasks(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LogoutTasks value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LogoutTasks>(value),
    );
  }
}

String _$logoutTasksHash() => r'a64d5733c5afec70613b925ee81e8775607b05e5';
