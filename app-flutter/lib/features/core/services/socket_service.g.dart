// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'socket_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(socketService)
final socketServiceProvider = SocketServiceProvider._();

final class SocketServiceProvider
    extends $FunctionalProvider<SocketService, SocketService, SocketService>
    with $Provider<SocketService> {
  SocketServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'socketServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$socketServiceHash();

  @$internal
  @override
  $ProviderElement<SocketService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SocketService create(Ref ref) {
    return socketService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SocketService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SocketService>(value),
    );
  }
}

String _$socketServiceHash() => r'264056401a0aa742f43d132bb123f3bf03718b28';

@ProviderFor(socketConnected)
final socketConnectedProvider = SocketConnectedProvider._();

final class SocketConnectedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  SocketConnectedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'socketConnectedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$socketConnectedHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return socketConnected(ref);
  }
}

String _$socketConnectedHash() => r'cfcb6a840ec7a649ae6e522a9a7ac542cfe2badb';

/// Counts how often the server closed the connection.

@ProviderFor(socketKicked)
final socketKickedProvider = SocketKickedProvider._();

/// Counts how often the server closed the connection.

final class SocketKickedProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Counts how often the server closed the connection.
  SocketKickedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'socketKickedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$socketKickedHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return socketKicked(ref);
  }
}

String _$socketKickedHash() => r'76e3cb11800a702b1d07ae7e3fcba08fe1c3ccb6';

@ProviderFor(socketEvents)
final socketEventsProvider = SocketEventsProvider._();

final class SocketEventsProvider
    extends
        $FunctionalProvider<
          AsyncValue<SocketEvent>,
          SocketEvent,
          Stream<SocketEvent>
        >
    with $FutureModifier<SocketEvent>, $StreamProvider<SocketEvent> {
  SocketEventsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'socketEventsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$socketEventsHash();

  @$internal
  @override
  $StreamProviderElement<SocketEvent> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SocketEvent> create(Ref ref) {
    return socketEvents(ref);
  }
}

String _$socketEventsHash() => r'9ccb8ac83ac6da5eb9c2fc54dd9de77c3b06fa5b';
