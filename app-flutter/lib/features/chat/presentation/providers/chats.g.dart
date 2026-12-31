// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chats.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Chat events for the acting profile, presence for all.

@ProviderFor(chatEvents)
final chatEventsProvider = ChatEventsProvider._();

/// Chat events for the acting profile, presence for all.

final class ChatEventsProvider
    extends
        $FunctionalProvider<
          AsyncValue<SocketEvent>,
          SocketEvent,
          Stream<SocketEvent>
        >
    with $FutureModifier<SocketEvent>, $StreamProvider<SocketEvent> {
  /// Chat events for the acting profile, presence for all.
  ChatEventsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatEventsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatEventsHash();

  @$internal
  @override
  $StreamProviderElement<SocketEvent> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SocketEvent> create(Ref ref) {
    return chatEvents(ref);
  }
}

String _$chatEventsHash() => r'352d848c6e4860093c66435dc576ed75c29dedb0';

/// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.

@ProviderFor(ChatList)
final chatListProvider = ChatListFamily._();

/// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.
final class ChatListProvider
    extends $AsyncNotifierProvider<ChatList, PagedItems<Chat>> {
  /// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.
  ChatListProvider._({
    required ChatListFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'chatListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chatListHash();

  @override
  String toString() {
    return r'chatListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ChatList create() => ChatList();

  @override
  bool operator ==(Object other) {
    return other is ChatListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chatListHash() => r'e51d33e2864ea2525fa3d51567f75054774e0f97';

/// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.

final class ChatListFamily extends $Family
    with
        $ClassFamilyOverride<
          ChatList,
          AsyncValue<PagedItems<Chat>>,
          PagedItems<Chat>,
          FutureOr<PagedItems<Chat>>,
          String
        > {
  ChatListFamily._()
    : super(
        retry: null,
        name: r'chatListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.

  ChatListProvider call(String path) =>
      ChatListProvider._(argument: path, from: this);

  @override
  String toString() => r'chatListProvider';
}

/// Chats of the acting profile: `/conversations?kind=inbox` or `kind=requests`.

abstract class _$ChatList extends $AsyncNotifier<PagedItems<Chat>> {
  late final _$args = ref.$arg as String;
  String get path => _$args;

  FutureOr<PagedItems<Chat>> build(String path);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PagedItems<Chat>>, PagedItems<Chat>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PagedItems<Chat>>, PagedItems<Chat>>,
              AsyncValue<PagedItems<Chat>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Actions on one chat, for the list and the chat page.

@ProviderFor(chatActions)
final chatActionsProvider = ChatActionsProvider._();

/// Actions on one chat, for the list and the chat page.

final class ChatActionsProvider
    extends $FunctionalProvider<ChatActions, ChatActions, ChatActions>
    with $Provider<ChatActions> {
  /// Actions on one chat, for the list and the chat page.
  ChatActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chatActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chatActionsHash();

  @$internal
  @override
  $ProviderElement<ChatActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ChatActions create(Ref ref) {
    return chatActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ChatActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ChatActions>(value),
    );
  }
}

String _$chatActionsHash() => r'e44dad6b2d89816d3e80887f69bf98afc1d8afdf';
