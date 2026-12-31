// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pushSource)
final pushSourceProvider = PushSourceProvider._();

final class PushSourceProvider
    extends $FunctionalProvider<PushSource, PushSource, PushSource>
    with $Provider<PushSource> {
  PushSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushSourceHash();

  @$internal
  @override
  $ProviderElement<PushSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PushSource create(Ref ref) {
    return pushSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushSource>(value),
    );
  }
}

String _$pushSourceHash() => r'f3daad98785a92bf4a1e7a048c59ce00c3fcb6b2';

/// Registers this phone while a user is logged in, and opens what was tapped.

@ProviderFor(PushRegistration)
final pushRegistrationProvider = PushRegistrationProvider._();

/// Registers this phone while a user is logged in, and opens what was tapped.
final class PushRegistrationProvider
    extends $NotifierProvider<PushRegistration, void> {
  /// Registers this phone while a user is logged in, and opens what was tapped.
  PushRegistrationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushRegistrationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushRegistrationHash();

  @$internal
  @override
  PushRegistration create() => PushRegistration();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$pushRegistrationHash() => r'76cc373c21f8a58d4a8482f7641b7c907d35f518';

/// Registers this phone while a user is logged in, and opens what was tapped.

abstract class _$PushRegistration extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
