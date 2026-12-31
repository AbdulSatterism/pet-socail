import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../posts/data/models.dart';
import '../../../social/data/models.dart';
import '../../../social/presentation/widgets/profile_list_view.dart';
import '../../data/models.dart';
import '../providers/outbox.dart';
import 'chat_list_view.dart';

/// Sends a post into a chat, or its link to another app.
Future<void> showShareSheet(BuildContext context, Post post) async {
  final l10n = AppLocalizations.of(context);
  final container = ProviderScope.containerOf(context);
  final chosen = await showTallSheet<ProfileSummary>(
    context,
    title: l10n.shareWith,
    builder: (sheet) => _Targets(
      post: post,
      onChosen: (profile) => Navigator.of(sheet).pop(profile),
    ),
  );
  if (chosen == null) return;
  container
      .read(outboxProvider.notifier)
      .add(to: chosen.id, kind: MessageKind.post, refId: post.id);
  if (context.mounted) showNotice(context, l10n.shareSent(chosen.name));
}

class _Targets extends ConsumerWidget {
  const _Targets({required this.post, required this.onChosen});

  final Post post;
  final ValueChanged<ProfileSummary> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final own = ref.watch(meProvider)?.active;
    Widget row(ProfileSummary profile) => ListTile(
      leading: ExcludeSemantics(
        child: AppAvatar(name: profile.name, imageUrl: profile.avatarUrl),
      ),
      title: Text(profile.name),
      onTap: () => onChosen(profile),
    );
    return DefaultTabController(
      length: own?.isPage ?? true ? 1 : 2,
      child: Column(
        children: [
          if (post.shareUrl case final url?)
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primary100,
                child: Icon(Iconsax.link_copy, color: AppColors.primary),
              ),
              title: Text(l10n.shareOutside),
              onTap: () {
                Navigator.of(context).pop();
                SharePlus.instance.share(ShareParams(text: url));
              },
            ),
          TabBar(
            tabs: [
              Tab(text: l10n.messages),
              if (own != null && !own.isPage) Tab(text: l10n.titleFriends),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ChatListView(
                  path: chatListPath(requests: false),
                  emptyTitle: l10n.messagesEmptyTitle,
                  emptyBody: l10n.messagesEmptyBody,
                  itemBuilder: (chat) => row(chat.other),
                ),
                if (own != null && !own.isPage)
                  ProfileListView(
                    path: '/profiles/${own.id}/friends',
                    rowBuilder: row,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
