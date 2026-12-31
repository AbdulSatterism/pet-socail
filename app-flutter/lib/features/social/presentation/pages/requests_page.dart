import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../data/models.dart';
import '../providers/paged_list.dart';
import '../providers/social.dart';
import '../widgets/profile_list_view.dart';

/// Waiting requests of the acting profile.
class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ProfileListView list(String kind, Widget Function(ProfileSummary) trailing) =>
        ProfileListView(
          path: '/requests/$kind',
          emptyTitle: l10n.requestsEmptyTitle,
          emptyBody: l10n.requestsEmptyBody,
          trailing: trailing,
        );
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.requestsTitle),
          titleTextStyle: Theme.of(context).textTheme.titleMedium,
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.requestsFriends),
              Tab(text: l10n.requestsFollowers),
              Tab(text: l10n.requestsSent),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            list('friends', (p) => _Answer(profile: p, isFriend: true)),
            list('followers', (p) => _Answer(profile: p, isFriend: false)),
            list('sent', (p) => _TakeBack(profile: p)),
          ],
        ),
      ),
    );
  }
}

/// Two buttons that take the row away once the server has the answer.
class _Answer extends ConsumerStatefulWidget {
  const _Answer({required this.profile, required this.isFriend});

  final ProfileSummary profile;
  final bool isFriend;

  @override
  ConsumerState<_Answer> createState() => _AnswerState();
}

class _AnswerState extends ConsumerState<_Answer> {
  bool _busy = false;

  Future<void> _answer({required bool accept}) async {
    setState(() => _busy = true);
    final actions = ref.read(profileDetailProvider(widget.profile.id).notifier);
    await runAction(
      context,
      () => widget.isFriend
          ? actions.answerFriend(accept: accept)
          : actions.answerFollower(accept: accept),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_busy) return const SizedBox.square(dimension: 24, child: CircularProgressIndicator());
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.decline,
          onPressed: () => _answer(accept: false),
          icon: const Icon(Iconsax.close_circle_copy, color: AppColors.textMuted),
        ),
        IconButton.filled(
          tooltip: l10n.accept,
          onPressed: () => _answer(accept: true),
          icon: const Icon(Iconsax.tick_circle_copy),
        ),
      ],
    );
  }
}

class _TakeBack extends ConsumerWidget {
  const _TakeBack({required this.profile});

  final ProfileSummary profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () async {
      final list = ref.read(profileListProvider('/requests/sent').notifier);
      final actions = ref.read(profileDetailProvider(profile.id).notifier);
      if (await runAction(context, actions.removeFriend) && context.mounted) {
        list.remove(profile.id);
      }
    },
    child: Text(AppLocalizations.of(context).cancel),
  );
}
