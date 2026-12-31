import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/router/routes.dart';
import '../../../notifications/presentation/providers/notifications.dart';
import '../widgets/chat_list_view.dart';

/// Chats of the acting profile, with the requests on top.
class MessagesPage extends ConsumerStatefulWidget {
  const MessagesPage({super.key});

  @override
  ConsumerState<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends ConsumerState<MessagesPage> {
  final _text = TextEditingController();
  Timer? _pause;
  String _query = '';

  @override
  void dispose() {
    _pause?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final own = ref.watch(activeProfileIdProvider);
    final requests = ref.watch(unreadCountersProvider).requestsOf(own);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.messages),
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Semantics(
              label: l10n.messagesSearch,
              child: TextField(
                controller: _text,
                maxLength: 60,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: l10n.messagesSearch,
                  fillColor: AppColors.field,
                  prefixIcon: const Icon(Iconsax.search_normal_copy, size: 20),
                ),
              ),
            ),
          ),
          Expanded(
            child: ChatListView(
              path: chatListPath(requests: false, query: _query),
              emptyTitle: emptyChatsTitle(l10n, _query),
              emptyBody: _query.isEmpty ? l10n.messagesEmptyBody : l10n.searchEmptyBody,
              header: [
                if (_query.isEmpty)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: const CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary100,
                      child: Icon(Iconsax.message_question, color: AppColors.primary),
                    ),
                    title: Text(l10n.messageRequests),
                    subtitle: requests == 0 ? null : Text(l10n.requestsWaiting(requests)),
                    trailing: const Icon(Iconsax.arrow_right_3_copy, size: 18),
                    onTap: () => context.push(Routes.messageRequests),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// First messages of profiles that are not friends.
class MessageRequestsPage extends StatelessWidget {
  const MessageRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.messageRequests), titleTextStyle: text.titleMedium),
      body: ChatListView(
        path: chatListPath(requests: true),
        emptyTitle: l10n.requestsEmptyTitle,
        emptyBody: l10n.requestsEmptyBody,
        header: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.messageRequestsHint, style: text.bodySmall),
          ),
        ],
      ),
    );
  }
}
