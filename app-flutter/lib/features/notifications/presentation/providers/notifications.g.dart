// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notifications.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Unread numbers. The server says when they change; the app then asks for them.

@ProviderFor(UnreadCounters)
final unreadCountersProvider = UnreadCountersProvider._();

/// Unread numbers. The server says when they change; the app then asks for them.
final class UnreadCountersProvider
    extends $NotifierProvider<UnreadCounters, Counters> {
  /// Unread numbers. The server says when they change; the app then asks for them.
  UnreadCountersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unreadCountersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unreadCountersHash();

  @$internal
  @override
  UnreadCounters create() => UnreadCounters();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Counters value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Counters>(value),
    );
  }
}

String _$unreadCountersHash() => r'b420bf06f009d86be26ce207e0ffe996488ffda3';

/// Unread numbers. The server says when they change; the app then asks for them.

abstract class _$UnreadCounters extends $Notifier<Counters> {
  Counters build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Counters, Counters>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Counters, Counters>,
              Counters,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(NotificationList)
final notificationListProvider = NotificationListProvider._();

final class NotificationListProvider
    extends
        $AsyncNotifierProvider<NotificationList, PagedItems<AppNotification>> {
  NotificationListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationListHash();

  @$internal
  @override
  NotificationList create() => NotificationList();
}

String _$notificationListHash() => r'7ca2ac9f6b7f593ae254fc0e4ca7da843093495e';

abstract class _$NotificationList
    extends $AsyncNotifier<PagedItems<AppNotification>> {
  FutureOr<PagedItems<AppNotification>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedItems<AppNotification>>,
              PagedItems<AppNotification>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedItems<AppNotification>>,
                PagedItems<AppNotification>
              >,
              AsyncValue<PagedItems<AppNotification>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Opens the page behind a notification, as the pet it is for.

@ProviderFor(openTarget)
final openTargetProvider = OpenTargetProvider._();

/// Opens the page behind a notification, as the pet it is for.

final class OpenTargetProvider
    extends
        $FunctionalProvider<
          Future<void> Function(Target target),
          Future<void> Function(Target target),
          Future<void> Function(Target target)
        >
    with $Provider<Future<void> Function(Target target)> {
  /// Opens the page behind a notification, as the pet it is for.
  OpenTargetProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openTargetProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openTargetHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function(Target target)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function(Target target) create(Ref ref) {
    return openTarget(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function(Target target) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Future<void> Function(Target target)>(value),
    );
  }
}

String _$openTargetHash() => r'1f26ee61090642caacc5f804600d0e366fcf379a';
