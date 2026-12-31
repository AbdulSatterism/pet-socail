// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'comments.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Comments of a post (newest first) or replies to a comment (oldest first).

@ProviderFor(CommentList)
final commentListProvider = CommentListFamily._();

/// Comments of a post (newest first) or replies to a comment (oldest first).
final class CommentListProvider
    extends $AsyncNotifierProvider<CommentList, PagedItems<Comment>> {
  /// Comments of a post (newest first) or replies to a comment (oldest first).
  CommentListProvider._({
    required CommentListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'commentListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$commentListHash();

  @override
  String toString() {
    return r'commentListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CommentList create() => CommentList();

  @override
  bool operator ==(Object other) {
    return other is CommentListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$commentListHash() => r'9ff3ca8bbb04c638420c0d54b554a0abce7b75cc';

/// Comments of a post (newest first) or replies to a comment (oldest first).

final class CommentListFamily extends $Family
    with
        $ClassFamilyOverride<
          CommentList,
          AsyncValue<PagedItems<Comment>>,
          PagedItems<Comment>,
          FutureOr<PagedItems<Comment>>,
          String
        > {
  CommentListFamily._()
    : super(
        retry: null,
        name: r'commentListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Comments of a post (newest first) or replies to a comment (oldest first).

  CommentListProvider call(String path) =>
      CommentListProvider._(argument: path, from: this);

  @override
  String toString() => r'commentListProvider';
}

/// Comments of a post (newest first) or replies to a comment (oldest first).

abstract class _$CommentList extends $AsyncNotifier<PagedItems<Comment>> {
  late final _$args = ref.$arg as String;
  String get path => _$args;

  FutureOr<PagedItems<Comment>> build(String path);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PagedItems<Comment>>, PagedItems<Comment>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PagedItems<Comment>>, PagedItems<Comment>>,
              AsyncValue<PagedItems<Comment>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Writes and deletes. Both show at once and are undone when the server refuses.

@ProviderFor(CommentWriter)
final commentWriterProvider = CommentWriterFamily._();

/// Writes and deletes. Both show at once and are undone when the server refuses.
final class CommentWriterProvider
    extends $NotifierProvider<CommentWriter, void> {
  /// Writes and deletes. Both show at once and are undone when the server refuses.
  CommentWriterProvider._({
    required CommentWriterFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'commentWriterProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$commentWriterHash();

  @override
  String toString() {
    return r'commentWriterProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CommentWriter create() => CommentWriter();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CommentWriterProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$commentWriterHash() => r'497611f0860021197141bb82c2bc6889b6abcdd7';

/// Writes and deletes. Both show at once and are undone when the server refuses.

final class CommentWriterFamily extends $Family
    with $ClassFamilyOverride<CommentWriter, void, void, void, String> {
  CommentWriterFamily._()
    : super(
        retry: null,
        name: r'commentWriterProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Writes and deletes. Both show at once and are undone when the server refuses.

  CommentWriterProvider call(String postId) =>
      CommentWriterProvider._(argument: postId, from: this);

  @override
  String toString() => r'commentWriterProvider';
}

/// Writes and deletes. Both show at once and are undone when the server refuses.

abstract class _$CommentWriter extends $Notifier<void> {
  late final _$args = ref.$arg as String;
  String get postId => _$args;

  void build(String postId);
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
    return element.handleCreate(ref, () => build(_$args));
  }
}
