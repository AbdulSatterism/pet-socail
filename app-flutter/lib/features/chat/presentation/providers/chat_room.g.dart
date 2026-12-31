// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_room.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The open chat with one profile.

@ProviderFor(ChatRoom)
final chatRoomProvider = ChatRoomFamily._();

/// The open chat with one profile.
final class ChatRoomProvider
    extends $AsyncNotifierProvider<ChatRoom, ChatRoomState> {
  /// The open chat with one profile.
  ChatRoomProvider._({
    required ChatRoomFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'chatRoomProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$chatRoomHash();

  @override
  String toString() {
    return r'chatRoomProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  ChatRoom create() => ChatRoom();

  @override
  bool operator ==(Object other) {
    return other is ChatRoomProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$chatRoomHash() => r'0b681cfc86f1a8971764fbc33a7b00b40c1e42c8';

/// The open chat with one profile.

final class ChatRoomFamily extends $Family
    with
        $ClassFamilyOverride<
          ChatRoom,
          AsyncValue<ChatRoomState>,
          ChatRoomState,
          FutureOr<ChatRoomState>,
          String
        > {
  ChatRoomFamily._()
    : super(
        retry: null,
        name: r'chatRoomProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The open chat with one profile.

  ChatRoomProvider call(String otherId) =>
      ChatRoomProvider._(argument: otherId, from: this);

  @override
  String toString() => r'chatRoomProvider';
}

/// The open chat with one profile.

abstract class _$ChatRoom extends $AsyncNotifier<ChatRoomState> {
  late final _$args = ref.$arg as String;
  String get otherId => _$args;

  FutureOr<ChatRoomState> build(String otherId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ChatRoomState>, ChatRoomState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ChatRoomState>, ChatRoomState>,
              AsyncValue<ChatRoomState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
