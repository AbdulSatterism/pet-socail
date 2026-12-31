import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/presentation/widgets/time_ago.dart';
import '../../../core/services/socket_service.dart';
import '../../../social/presentation/widgets/profile_tile.dart';
import '../../data/models.dart';
import '../providers/notifications.dart';

/// News for all own pets and pages.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = notificationListProvider;
    final list = ref.watch(provider);
    final unread = ref.watch(unreadCountersProvider).notifications;
    // Something new came in while the page is open.
    ref.listen(unreadCountersProvider, (before, now) {
      if (now.notifications > (before?.notifications ?? 0)) ref.invalidate(provider);
    });
    ref.watch(socketConnectedProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.notifications),
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
        actions: [
          if (unread > 0)
            IconButton(
              tooltip: l10n.notificationsAllRead,
              onPressed: () => runAction(context, ref.read(provider.notifier).markAllRead),
              icon: const Icon(Iconsax.tick_circle_copy),
            ),
        ],
      ),
      body: PagedView(
        list: list,
        onRefresh: () => ref.refreshQuietly(provider.future),
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        skeleton: const ProfileTilesSkeleton(),
        empty: EmptyView(
          icon: Iconsax.notification,
          title: l10n.notificationsEmptyTitle,
          body: l10n.notificationsEmptyBody,
        ),
        itemBuilder: (_, item) => _Row(key: ValueKey(item.id), item: item),
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({required this.item, super.key});

  final AppNotification item;

  String _text(AppLocalizations l10n, Me? me) {
    final name = item.actorName ?? '';
    final who = item.othersCount == 0 ? name : l10n.whoMany(name, item.othersCount);
    final pet = me?.profiles.where((p) => p.id == item.profileId).firstOrNull?.name ?? '';
    return switch (item.type) {
      'FOLLOW' when item.entityType == 'FOLLOW_REQUEST' => l10n.nFollowRequest(who, pet),
      'FOLLOW' => l10n.nFollow(who, pet),
      'FRIEND_REQUEST' => l10n.nFriendRequest(who, pet),
      'FRIEND_ACCEPTED' => l10n.nFriendAccepted(who, pet),
      'POST_REACTION' => l10n.nReaction(who, pet),
      'COMMENT' => l10n.nComment(who, pet),
      'COMMENT_REPLY' => l10n.nReply(who, pet),
      'MENTION' => l10n.nMention(who, pet),
      _ => item.title ?? '',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final me = ref.watch(meProvider);
    final body = item.body;
    return Material(
      color: item.read ? Colors.transparent : AppColors.primary100,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: item.actorName == null
            ? const CircleAvatar(
                backgroundColor: AppColors.primary200,
                child: Icon(Iconsax.notification_copy, color: AppColors.primary),
              )
            : ExcludeSemantics(
                child: AppAvatar(name: item.actorName!, imageUrl: item.actorAvatarUrl),
              ),
        title: Text(
          _text(AppLocalizations.of(context), me),
          style: item.read ? text.bodyMedium : text.titleSmall,
        ),
        subtitle: Text(
          [?body, timeAgo(context, item.createdAt)].join('\n'),
          maxLines: item.actorName == null ? null : 2,
          overflow: item.actorName == null ? null : TextOverflow.ellipsis,
          style: text.bodySmall,
        ),
        onTap: () {
          ref.read(notificationListProvider.notifier).markRead(item).ignore();
          ref.read(openTargetProvider)((
            type: item.type,
            profileId: item.profileId,
            entityType: item.entityType,
            entityId: item.entityId,
          ));
        },
      ),
    );
  }
}
