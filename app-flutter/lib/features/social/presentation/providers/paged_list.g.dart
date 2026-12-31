// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'paged_list.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Profiles from any list of the API, such as `/profiles/x/followers`.

@ProviderFor(ProfileList)
final profileListProvider = ProfileListFamily._();

/// Profiles from any list of the API, such as `/profiles/x/followers`.
final class ProfileListProvider
    extends $AsyncNotifierProvider<ProfileList, PagedItems<ProfileSummary>> {
  /// Profiles from any list of the API, such as `/profiles/x/followers`.
  ProfileListProvider._({
    required ProfileListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileListHash();

  @override
  String toString() {
    return r'profileListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProfileList create() => ProfileList();

  @override
  bool operator ==(Object other) {
    return other is ProfileListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileListHash() => r'8c24096db29f04073cc9ec82f5b85272ebeb9ad5';

/// Profiles from any list of the API, such as `/profiles/x/followers`.

final class ProfileListFamily extends $Family
    with
        $ClassFamilyOverride<
          ProfileList,
          AsyncValue<PagedItems<ProfileSummary>>,
          PagedItems<ProfileSummary>,
          FutureOr<PagedItems<ProfileSummary>>,
          String
        > {
  ProfileListFamily._()
    : super(
        retry: null,
        name: r'profileListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Profiles from any list of the API, such as `/profiles/x/followers`.

  ProfileListProvider call(String path) =>
      ProfileListProvider._(argument: path, from: this);

  @override
  String toString() => r'profileListProvider';
}

/// Profiles from any list of the API, such as `/profiles/x/followers`.

abstract class _$ProfileList
    extends $AsyncNotifier<PagedItems<ProfileSummary>> {
  late final _$args = ref.$arg as String;
  String get path => _$args;

  FutureOr<PagedItems<ProfileSummary>> build(String path);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedItems<ProfileSummary>>,
              PagedItems<ProfileSummary>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedItems<ProfileSummary>>,
                PagedItems<ProfileSummary>
              >,
              AsyncValue<PagedItems<ProfileSummary>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
