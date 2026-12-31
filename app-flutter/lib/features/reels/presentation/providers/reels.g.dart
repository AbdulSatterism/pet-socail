// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reels.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One sound control for every reel: a tap on any reel mutes them all.

@ProviderFor(ReelMuted)
final reelMutedProvider = ReelMutedProvider._();

/// One sound control for every reel: a tap on any reel mutes them all.
final class ReelMutedProvider extends $NotifierProvider<ReelMuted, bool> {
  /// One sound control for every reel: a tap on any reel mutes them all.
  ReelMutedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reelMutedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reelMutedHash();

  @$internal
  @override
  ReelMuted create() => ReelMuted();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$reelMutedHash() => r'8c71a6026cd46d70f9eef7945d31d8033fb43c66';

/// One sound control for every reel: a tap on any reel mutes them all.

abstract class _$ReelMuted extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Uploads a reel video with progress, then publishes it. A lost connection is tried again.

@ProviderFor(ReelUploader)
final reelUploaderProvider = ReelUploaderProvider._();

/// Uploads a reel video with progress, then publishes it. A lost connection is tried again.
final class ReelUploaderProvider
    extends $NotifierProvider<ReelUploader, List<ReelUpload>> {
  /// Uploads a reel video with progress, then publishes it. A lost connection is tried again.
  ReelUploaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reelUploaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reelUploaderHash();

  @$internal
  @override
  ReelUploader create() => ReelUploader();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ReelUpload> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ReelUpload>>(value),
    );
  }
}

String _$reelUploaderHash() => r'6d76d8b5a6a471913cfa84fc0d9d76f4b1009867';

/// Uploads a reel video with progress, then publishes it. A lost connection is tried again.

abstract class _$ReelUploader extends $Notifier<List<ReelUpload>> {
  List<ReelUpload> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<ReelUpload>, List<ReelUpload>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<ReelUpload>, List<ReelUpload>>,
              List<ReelUpload>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
