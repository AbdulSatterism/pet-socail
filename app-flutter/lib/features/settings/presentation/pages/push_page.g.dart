// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_page.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Which push messages are on, by category of the API.

@ProviderFor(PushSettings)
final pushSettingsProvider = PushSettingsProvider._();

/// Which push messages are on, by category of the API.
final class PushSettingsProvider
    extends $AsyncNotifierProvider<PushSettings, Map<String, bool>> {
  /// Which push messages are on, by category of the API.
  PushSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushSettingsHash();

  @$internal
  @override
  PushSettings create() => PushSettings();
}

String _$pushSettingsHash() => r'436c34cf1b96fef7922760578dd4157d5f46d09e';

/// Which push messages are on, by category of the API.

abstract class _$PushSettings extends $AsyncNotifier<Map<String, bool>> {
  FutureOr<Map<String, bool>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<Map<String, bool>>, Map<String, bool>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Map<String, bool>>, Map<String, bool>>,
              AsyncValue<Map<String, bool>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
