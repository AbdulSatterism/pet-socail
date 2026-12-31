import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/paged.dart';
import '../../../core/router/go_route.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/dio_client.dart';
import '../../../core/services/socket_service.dart';
import '../../data/models.dart';

part 'notifications.g.dart';

/// Unread numbers. The server says when they change; the app then asks for them.
@Riverpod(keepAlive: true)
class UnreadCounters extends _$UnreadCounters {
  Timer? _soon;

  @override
  Counters build() {
    final signedIn = ref.watch(meProvider.select((me) => me != null));
    ref.onDispose(() => _soon?.cancel());
    if (!signedIn) return const Counters();
    ref
      ..listen(socketConnectedProvider, (_, now) {
        if (now.value ?? false) refresh();
      })
      ..listen(socketEventsProvider, (_, event) {
        if (event.value?.name == 'counters') refresh();
      });
    refresh();
    return const Counters();
  }

  void refresh() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 200), () async {
      try {
        final json = await ref.read(dioClientProvider).get<Json>('/counters');
        if (ref.mounted) state = Counters.fromJson(json);
      } on ApiException {
        // The old numbers stay until the next change.
      }
    });
  }
}

@riverpod
class NotificationList extends _$NotificationList with PagedLoader<AppNotification> {
  @override
  Future<PagedItems<AppNotification>> build() => loadPage();

  @override
  Future<PageOf<AppNotification>> fetch(String? cursor) async {
    final page = await ref.read(dioClientProvider).getPage('/notifications', cursor: cursor);
    return PageOf([...page.items.map(AppNotification.fromJson)], page.nextCursor);
  }

  @override
  String idOf(AppNotification item) => item.id;

  Future<void> markRead(AppNotification item) async {
    if (item.read) return;
    change((items) => [for (final n in items) n.id == item.id ? n.asRead() : n]);
    await ref
        .read(dioClientProvider)
        .post<void>('/notifications/read', body: {'id': item.id});
  }

  /// Everything that the user could see here. Newer ones stay unread.
  Future<void> markAllRead() async {
    final newest = state.value?.items.firstOrNull;
    if (newest == null) return;
    await ref
        .read(dioClientProvider)
        .post<void>(
          '/notifications/read',
          body: {'before': newest.createdAt.toUtc().toIso8601String()},
        );
    change((items) => [for (final n in items) n.asRead()]);
  }
}

/// What a notification or a push is about.
typedef Target = ({String? type, String? profileId, String? entityType, String? entityId});

/// Opens the page behind a notification, as the pet it is for.
@Riverpod(keepAlive: true)
Future<void> Function(Target target) openTarget(Ref ref) => (target) async {
  final (:type, :profileId, :entityType, :entityId) = target;
  final me = ref.read(meProvider);
  if (me == null) return;
  if (profileId != null &&
      profileId != me.active?.id &&
      me.profiles.any((p) => p.id == profileId)) {
    try {
      await ref.read(sessionProvider.notifier).switchTo(profileId);
    } on ApiException {
      return;
    }
  }
  final page = switch (entityType) {
    _ when type == 'FRIEND_REQUEST' => Routes.requests,
    'FOLLOW_REQUEST' => Routes.requests,
    'CHAT' when entityId != null => Routes.chat(entityId),
    'POST' when entityId != null => Routes.post(entityId),
    'PROFILE' when entityId != null => Routes.profileOf(entityId),
    _ => null,
  };
  if (page != null) unawaited(ref.read(routerProvider).push<void>(page));
};
