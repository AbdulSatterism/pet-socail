import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../social/presentation/widgets/profile_tile.dart';
import '../../data/models.dart';
import '../providers/chats.dart';
import 'chat_tile.dart';

String chatListPath({required bool requests, String query = ''}) => Uri(
  path: '/conversations',
  queryParameters: {
    'kind': requests ? 'requests' : 'inbox',
    if (query.isNotEmpty) 'q': query,
  },
).toString();

class ChatListView extends ConsumerWidget {
  const ChatListView({
    required this.path,
    required this.emptyTitle,
    required this.emptyBody,
    this.header = const [],
    this.itemBuilder,
    super.key,
  });

  final String path;
  final String emptyTitle;
  final String emptyBody;
  final List<Widget> header;
  final Widget Function(Chat chat)? itemBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = chatListProvider(path);
    return PagedView(
      list: ref.watch(provider),
      header: header,
      onRefresh: () => ref.refreshQuietly(provider.future),
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      skeleton: const ProfileTilesSkeleton(),
      empty: EmptyView(icon: Iconsax.messages, title: emptyTitle, body: emptyBody),
      itemBuilder: (_, chat) =>
          itemBuilder?.call(chat) ?? ChatTile(key: ValueKey(chat.id), chat: chat),
    );
  }
}

/// The title of a list that is searched.
String emptyChatsTitle(AppLocalizations l10n, String query) =>
    query.isEmpty ? l10n.messagesEmptyTitle : l10n.searchEmptyTitle;
