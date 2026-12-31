// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stories.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Stories on Home: the own ones first, then follows and friends with something new.

@ProviderFor(StoryRow)
final storyRowProvider = StoryRowProvider._();

/// Stories on Home: the own ones first, then follows and friends with something new.
final class StoryRowProvider
    extends $AsyncNotifierProvider<StoryRow, List<StoryGroup>> {
  /// Stories on Home: the own ones first, then follows and friends with something new.
  StoryRowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storyRowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storyRowHash();

  @$internal
  @override
  StoryRow create() => StoryRow();
}

String _$storyRowHash() => r'd58a1194e39b3f6d231b221681de4a65236f1380';

/// Stories on Home: the own ones first, then follows and friends with something new.

abstract class _$StoryRow extends $AsyncNotifier<List<StoryGroup>> {
  FutureOr<List<StoryGroup>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<StoryGroup>>, List<StoryGroup>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<StoryGroup>>, List<StoryGroup>>,
              AsyncValue<List<StoryGroup>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Running stories of one profile, for the ring on its page.

@ProviderFor(profileStories)
final profileStoriesProvider = ProfileStoriesFamily._();

/// Running stories of one profile, for the ring on its page.

final class ProfileStoriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Story>>,
          List<Story>,
          FutureOr<List<Story>>
        >
    with $FutureModifier<List<Story>>, $FutureProvider<List<Story>> {
  /// Running stories of one profile, for the ring on its page.
  ProfileStoriesProvider._({
    required ProfileStoriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'profileStoriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$profileStoriesHash();

  @override
  String toString() {
    return r'profileStoriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Story>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Story>> create(Ref ref) {
    final argument = this.argument as String;
    return profileStories(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileStoriesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$profileStoriesHash() => r'6f8ca07a05387d6ce697c24905ee72e382c1e5f2';

/// Running stories of one profile, for the ring on its page.

final class ProfileStoriesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Story>>, String> {
  ProfileStoriesFamily._()
    : super(
        retry: null,
        name: r'profileStoriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Running stories of one profile, for the ring on its page.

  ProfileStoriesProvider call(String profileId) =>
      ProfileStoriesProvider._(argument: profileId, from: this);

  @override
  String toString() => r'profileStoriesProvider';
}

/// Actions on one story. The viewer keeps what it shows itself.

@ProviderFor(storyActions)
final storyActionsProvider = StoryActionsProvider._();

/// Actions on one story. The viewer keeps what it shows itself.

final class StoryActionsProvider
    extends $FunctionalProvider<StoryActions, StoryActions, StoryActions>
    with $Provider<StoryActions> {
  /// Actions on one story. The viewer keeps what it shows itself.
  StoryActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storyActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storyActionsHash();

  @$internal
  @override
  $ProviderElement<StoryActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StoryActions create(Ref ref) {
    return storyActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StoryActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StoryActions>(value),
    );
  }
}

String _$storyActionsHash() => r'93b46245d2cf6a3e3b56b0fecadca81af99bc6be';
