import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/router/routes.dart';
import '../../../social/data/models.dart';
import '../../../social/presentation/widgets/profile_actions.dart';
import '../../../social/presentation/widgets/report_sheet.dart';
import '../../data/models.dart';
import '../providers/posts.dart';

enum _Choice { edit, delete, report, author }

/// Edit and delete for the author; report and the author's menu for everyone else.
Future<void> showPostMenu(BuildContext context, Post post) async {
  final l10n = AppLocalizations.of(context);
  final container = ProviderScope.containerOf(context);
  final isMine = container.read(activeProfileIdProvider) == post.author.id;
  final choice = await showAppSheet<_Choice>(
    context,
    title: l10n.moreActions,
    builder: (sheet) => Column(
      children: [
        for (final (choice, label) in [
          if (isMine) ...[
            (_Choice.edit, l10n.edit),
            (_Choice.delete, l10n.delete),
          ] else if (!post.author.relation.isOwn) ...[
            (_Choice.report, l10n.report),
            (_Choice.author, l10n.aboutProfile(post.author.name)),
          ],
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              label,
              style: TextStyle(color: choice == _Choice.delete ? AppColors.danger : null),
            ),
            onTap: () => Navigator.of(sheet).pop(choice),
          ),
        // A post of another own pet: that pet has to act first.
        if (!isMine && post.author.relation.isOwn)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.petOwner(post.author.ownerName ?? '')),
            subtitle: Text(l10n.switchProfile),
            onTap: () => Navigator.of(sheet).pop(),
          ),
      ],
    ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _Choice.edit:
      await context.push(Routes.editPost(post.id));
    case _Choice.report:
      await showReportSheet(context, ReportTarget.post, post.id);
    case _Choice.author:
      await showProfileActions(context, post.author.id);
    case _Choice.delete:
      final sure = await askFirst(
        context,
        title: l10n.postDeleteQuestion,
        action: l10n.postDelete,
      );
      if (!sure || !context.mounted) return;
      final store = container.read(postStoreProvider.notifier);
      if (await runAction(context, () => store.delete(post.id)) && context.mounted) {
        showNotice(context, l10n.postDeleted);
      }
  }
}
