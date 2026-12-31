import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';

/// Shown after a login while the account waits for deletion.
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key});

  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> with FormAction {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = ref.watch(meProvider)?.deleteAfter?.toLocal();
    final session = ref.read(sessionProvider.notifier);
    return AuthScaffold(
      title: l10n.restoreTitle,
      subtitle: date == null
          ? null
          : Text(l10n.restoreBody(MaterialLocalizations.of(context).formatMediumDate(date))),
      children: [
        FormMessage(message),
        AppButton(
          label: l10n.restoreButton,
          loading: busy,
          onPressed: () => submit(session.cancelDeletion),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: l10n.logOut,
          kind: AppButtonKind.secondary,
          onPressed: session.logOut,
        ),
      ],
    );
  }
}
