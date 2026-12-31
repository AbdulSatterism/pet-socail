// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'posts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Every loaded post by id. Lists hold ids only, so a paw given in one place shows in all.

@ProviderFor(PostStore)
final postStoreProvider = PostStoreProvider._();

/// Every loaded post by id. Lists hold ids only, so a paw given in one place shows in all.
final class PostStoreProvider
    extends $NotifierProvider<PostStore, Map<String, Post>> {
  /// Every loaded post by id. Lists hold ids only, so a paw given in one place shows in all.
  PostStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'postStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$postStoreHash();

  @$internal
  @override
  PostStore create() => PostStore();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, Post> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, Post>>(value),
    );
  }
}

String _$postStoreHash() => r'd4d57084effacb9b75b78502aff358eeb7b348d7';

/// Every loaded post by id. Lists hold ids only, so a paw given in one place shows in all.

abstract class _$PostStore extends $Notifier<Map<String, Post>> {
  Map<String, Post> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, Post>, Map<String, Post>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, Post>, Map<String, Post>>,
              Map<String, Post>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(post)
final postProvider = PostFamily._();

final class PostProvider extends $FunctionalProvider<Post?, Post?, Post?>
    with $Provider<Post?> {
  PostProvider._({
    required PostFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'postProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$postHash();

  @override
  String toString() {
    return r'postProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<Post?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Post? create(Ref ref) {
    final argument = this.argument as String;
    return post(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Post? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Post?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PostProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$postHash() => r'84742c9dd8460278d2d371b7fa9e26bda9413db1';

final class PostFamily extends $Family
    with $FunctionalFamilyOverride<Post?, String> {
  PostFamily._()
    : super(
        retry: null,
        name: r'postProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  PostProvider call(String id) => PostProvider._(argument: id, from: this);

  @override
  String toString() => r'postProvider';
}

/// Ids of the posts of any list of the API, such as `/feed`.

@ProviderFor(PostList)
final postListProvider = PostListFamily._();

/// Ids of the posts of any list of the API, such as `/feed`.
final class PostListProvider
    extends $AsyncNotifierProvider<PostList, PagedItems<String>> {
  /// Ids of the posts of any list of the API, such as `/feed`.
  PostListProvider._({
    required PostListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'postListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$postListHash();

  @override
  String toString() {
    return r'postListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PostList create() => PostList();

  @override
  bool operator ==(Object other) {
    return other is PostListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$postListHash() => r'aa17844a38786220d7fed7139be229737fda9382';

/// Ids of the posts of any list of the API, such as `/feed`.

final class PostListFamily extends $Family
    with
        $ClassFamilyOverride<
          PostList,
          AsyncValue<PagedItems<String>>,
          PagedItems<String>,
          FutureOr<PagedItems<String>>,
          String
        > {
  PostListFamily._()
    : super(
        retry: null,
        name: r'postListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Ids of the posts of any list of the API, such as `/feed`.

  PostListProvider call(String path) =>
      PostListProvider._(argument: path, from: this);

  @override
  String toString() => r'postListProvider';
}

/// Ids of the posts of any list of the API, such as `/feed`.

abstract class _$PostList extends $AsyncNotifier<PagedItems<String>> {
  late final _$args = ref.$arg as String;
  String get path => _$args;

  FutureOr<PagedItems<String>> build(String path);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PagedItems<String>>, PagedItems<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PagedItems<String>>, PagedItems<String>>,
              AsyncValue<PagedItems<String>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
