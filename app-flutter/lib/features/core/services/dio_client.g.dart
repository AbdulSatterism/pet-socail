// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dio_client.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(actingProfile)
final actingProfileProvider = ActingProfileProvider._();

final class ActingProfileProvider
    extends $FunctionalProvider<ActingProfile, ActingProfile, ActingProfile>
    with $Provider<ActingProfile> {
  ActingProfileProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'actingProfileProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$actingProfileHash();

  @$internal
  @override
  $ProviderElement<ActingProfile> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ActingProfile create(Ref ref) {
    return actingProfile(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActingProfile value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActingProfile>(value),
    );
  }
}

String _$actingProfileHash() => r'8f0ae12f5158568460c02b8ea1770740cd0a689d';

@ProviderFor(dioClient)
final dioClientProvider = DioClientProvider._();

final class DioClientProvider
    extends $FunctionalProvider<DioClient, DioClient, DioClient>
    with $Provider<DioClient> {
  DioClientProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dioClientProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dioClientHash();

  @$internal
  @override
  $ProviderElement<DioClient> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DioClient create(Ref ref) {
    return dioClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DioClient value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DioClient>(value),
    );
  }
}

String _$dioClientHash() => r'41cc76931dcc41f36b3cb41a733bb12247e35b39';
