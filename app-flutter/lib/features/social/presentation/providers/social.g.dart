// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'social.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// One profile, seen by the acting one. Every action answers with the new state.

@ProviderFor(ProfileDetail)
final profileDetailProvider = ProfileDetailFamily._();

/// One profile, seen by the acting one. Every action answers with the new state.
final class ProfileDetailProvider
    extends $AsyncNotifierProvider<ProfileDetail, Profile> {
  /// One profile, seen by the acting one. Every action answers with the new state.
  ProfileDetailProvider._({
    required ProfileDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileDetailHash();

  @override
  String toString() {
    return r'profileDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ProfileDetail create() => ProfileDetail();

  @override
  bool operator ==(Object other) {
    return other is ProfileDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileDetailHash() => r'ec70f3420f88ce3683f70b540601b9b7547e89e6';

/// One profile, seen by the acting one. Every action answers with the new state.

final class ProfileDetailFamily extends $Family
    with
        $ClassFamilyOverride<
          ProfileDetail,
          AsyncValue<Profile>,
          Profile,
          FutureOr<Profile>,
          String
        > {
  ProfileDetailFamily._()
    : super(
        retry: null,
        name: r'profileDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One profile, seen by the acting one. Every action answers with the new state.

  ProfileDetailProvider call(String id) =>
      ProfileDetailProvider._(argument: id, from: this);

  @override
  String toString() => r'profileDetailProvider';
}

/// One profile, seen by the acting one. Every action answers with the new state.

abstract class _$ProfileDetail extends $AsyncNotifier<Profile> {
  late final _$args = ref.$arg as String;
  String get id => _$args;

  FutureOr<Profile> build(String id);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Profile>, Profile>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Profile>, Profile>,
              AsyncValue<Profile>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(sendReport)
final sendReportProvider = SendReportProvider._();

final class SendReportProvider
    extends $FunctionalProvider<ReportSender, ReportSender, ReportSender>
    with $Provider<ReportSender> {
  SendReportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sendReportProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sendReportHash();

  @$internal
  @override
  $ProviderElement<ReportSender> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReportSender create(Ref ref) {
    return sendReport(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReportSender value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReportSender>(value),
    );
  }
}

String _$sendReportHash() => r'9e82418814b00c860797c6171f3f93f4e609edc4';

@ProviderFor(suggested)
final suggestedProvider = SuggestedProvider._();

final class SuggestedProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProfileSummary>>,
          List<ProfileSummary>,
          FutureOr<List<ProfileSummary>>
        >
    with
        $FutureModifier<List<ProfileSummary>>,
        $FutureProvider<List<ProfileSummary>> {
  SuggestedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'suggestedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$suggestedHash();

  @$internal
  @override
  $FutureProviderElement<List<ProfileSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProfileSummary>> create(Ref ref) {
    return suggested(ref);
  }
}

String _$suggestedHash() => r'03f5714e3d15f4551cc2bc3f10c95efe003ae7d0';

/// Profiles opened from the search page. Only their ids are kept on the phone, so
/// a profile that is blocked or gone does not show up here either.

@ProviderFor(RecentProfiles)
final recentProfilesProvider = RecentProfilesProvider._();

/// Profiles opened from the search page. Only their ids are kept on the phone, so
/// a profile that is blocked or gone does not show up here either.
final class RecentProfilesProvider
    extends $AsyncNotifierProvider<RecentProfiles, List<ProfileSummary>> {
  /// Profiles opened from the search page. Only their ids are kept on the phone, so
  /// a profile that is blocked or gone does not show up here either.
  RecentProfilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentProfilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentProfilesHash();

  @$internal
  @override
  RecentProfiles create() => RecentProfiles();
}

String _$recentProfilesHash() => r'ba1c7a603e524ad79334f0ad6288f242d45c6b8b';

/// Profiles opened from the search page. Only their ids are kept on the phone, so
/// a profile that is blocked or gone does not show up here either.

abstract class _$RecentProfiles extends $AsyncNotifier<List<ProfileSummary>> {
  FutureOr<List<ProfileSummary>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<ProfileSummary>>, List<ProfileSummary>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<ProfileSummary>>,
                List<ProfileSummary>
              >,
              AsyncValue<List<ProfileSummary>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// All owners this user has blocked. Few people block more than one page of them.

@ProviderFor(BlockedOwners)
final blockedOwnersProvider = BlockedOwnersProvider._();

/// All owners this user has blocked. Few people block more than one page of them.
final class BlockedOwnersProvider
    extends $AsyncNotifierProvider<BlockedOwners, List<BlockedOwner>> {
  /// All owners this user has blocked. Few people block more than one page of them.
  BlockedOwnersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'blockedOwnersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$blockedOwnersHash();

  @$internal
  @override
  BlockedOwners create() => BlockedOwners();
}

String _$blockedOwnersHash() => r'df9078f22bae494a972edf467398ac633dccf113';

/// All owners this user has blocked. Few people block more than one page of them.

abstract class _$BlockedOwners extends $AsyncNotifier<List<BlockedOwner>> {
  FutureOr<List<BlockedOwner>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<BlockedOwner>>, List<BlockedOwner>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<BlockedOwner>>, List<BlockedOwner>>,
              AsyncValue<List<BlockedOwner>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
