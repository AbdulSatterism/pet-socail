// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'publisher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Uploads pictures one by one and then publishes. A lost connection is tried again for
/// about two minutes, and once more when the app comes back to the front.

@ProviderFor(Publisher)
final publisherProvider = PublisherProvider._();

/// Uploads pictures one by one and then publishes. A lost connection is tried again for
/// about two minutes, and once more when the app comes back to the front.
final class PublisherProvider
    extends $NotifierProvider<Publisher, List<Publication>> {
  /// Uploads pictures one by one and then publishes. A lost connection is tried again for
  /// about two minutes, and once more when the app comes back to the front.
  PublisherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'publisherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$publisherHash();

  @$internal
  @override
  Publisher create() => Publisher();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Publication> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Publication>>(value),
    );
  }
}

String _$publisherHash() => r'b64c3be552becdac9a2e9eb282f5f9ebbb2d29a1';

/// Uploads pictures one by one and then publishes. A lost connection is tried again for
/// about two minutes, and once more when the app comes back to the front.

abstract class _$Publisher extends $Notifier<List<Publication>> {
  List<Publication> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<Publication>, List<Publication>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<Publication>, List<Publication>>,
              List<Publication>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
