import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../data/models.dart';
import '../providers/social.dart';
import 'profile_view.dart';
import 'report_sheet.dart';

/// Everything one can do with another profile. Returns true after a block, because the
/// profile is gone for the user then.
Future<bool> showProfileActions(BuildContext context, String id) async {
  final done = await showAppSheet<_Choice>(
    context,
    title: AppLocalizations.of(context).moreActions,
    builder: (_) => _Actions(id: id),
  );
  if (done == null || !context.mounted) return false;
  switch (done) {
    case _Report(:final profile):
      await showReportSheet(context, ReportTarget.profile, profile.id);
      return false;
    case _Block(:final profile):
      return confirmBlock(context, profile);
  }
}

/// The menu under the "Following" button.
Future<bool> showFollowingMenu(BuildContext context, Profile profile) async {
  final l10n = AppLocalizations.of(context);
  final done = await showAppSheet<_Choice>(
    context,
    title: profile.name,
    builder: (sheet) => Consumer(
      builder: (_, ref, _) => Column(
        children: [
          _row(l10n.unfollow, () async {
            Navigator.of(sheet).pop();
            await runAction(
              context,
              () => ref.read(profileDetailProvider(profile.id).notifier).setFollow(follow: false),
            );
          }),
          _row(l10n.block, () => Navigator.of(sheet).pop(_Block(profile)), danger: true),
        ],
      ),
    ),
  );
  return done is _Block && context.mounted && await confirmBlock(context, profile);
}

sealed class _Choice {
  const _Choice(this.profile);

  final Profile profile;
}

class _Report extends _Choice {
  const _Report(super.profile);
}

class _Block extends _Choice {
  const _Block(super.profile);
}

Widget _row(String label, VoidCallback onTap, {bool danger = false}) => ListTile(
  contentPadding: EdgeInsets.zero,
  title: Text(label, style: TextStyle(color: danger ? AppColors.danger : null)),
  onTap: onTap,
);

class _Actions extends ConsumerWidget {
  const _Actions({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(profileDetailProvider(id));
    final profile = detail.value;
    if (profile == null) {
      return SizedBox(
        height: 220,
        child: detail.hasError && !detail.isLoading
            ? ErrorView(
                error: detail.error!,
                onRetry: () => ref.invalidate(profileDetailProvider(id)),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }

    final actions = ref.read(profileDetailProvider(id).notifier);
    Widget act(String label, Future<void> Function() action, {String? done}) => _row(label, () {
      // The page under the sheet shows a failure.
      final page = Navigator.of(context).context;
      Navigator.of(context).pop();
      runAction(page, action).then((worked) {
        if (worked && done != null && page.mounted) showNotice(page, done);
      });
    });
    final relation = profile.relation;
    return Column(
      children: [
        switch (relation.follow) {
          FollowState.none => act(l10n.follow, () => actions.setFollow(follow: true)),
          FollowState.requested => act(l10n.followCancel, () => actions.setFollow(follow: false)),
          FollowState.following => act(l10n.unfollow, () => actions.setFollow(follow: false)),
        },
        if (canBeFriends(ref, profile))
          ...switch (relation.friend) {
            FriendState.none => [act(l10n.addFriend, actions.addFriend)],
            FriendState.sent => [act(l10n.friendCancel, actions.removeFriend)],
            FriendState.received => [
              act(l10n.friendAccept, () => actions.answerFriend(accept: true)),
              act(l10n.friendDecline, () => actions.answerFriend(accept: false)),
            ],
            FriendState.friends => [act(l10n.unfriend, actions.removeFriend)],
          },
        relation.muted
            ? act(l10n.unmute, () => actions.setMuted(muted: false))
            : act(l10n.mute, () => actions.setMuted(muted: true), done: l10n.mutedNote),
        _row(l10n.block, () => Navigator.of(context).pop(_Block(profile)), danger: true),
        _row(l10n.report, () => Navigator.of(context).pop(_Report(profile))),
      ],
    );
  }
}

Future<bool> confirmBlock(BuildContext context, Profile profile) async {
  final l10n = AppLocalizations.of(context);
  final blocked = await showAppSheet<bool>(
    context,
    title: l10n.blockOwner(profile.ownerName ?? profile.name),
    builder: (_) => _BlockQuestion(profile: profile),
  );
  if (blocked != true) return false;
  if (context.mounted) showNotice(context, l10n.blockedDone);
  return true;
}

class _BlockQuestion extends ConsumerStatefulWidget {
  const _BlockQuestion({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_BlockQuestion> createState() => _BlockQuestionState();
}

class _BlockQuestionState extends ConsumerState<_BlockQuestion> {
  bool _busy = false;

  Future<void> _block() async {
    setState(() => _busy = true);
    final worked = await runAction(
      context,
      ref.read(profileDetailProvider(widget.profile.id).notifier).block,
    );
    if (mounted) Navigator.of(context).pop(worked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      spacing: 12,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.blockBody),
        AppButton(
          label: l10n.block,
          kind: AppButtonKind.danger,
          loading: _busy,
          onPressed: _block,
        ),
        AppButton(
          label: l10n.cancel,
          kind: AppButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
