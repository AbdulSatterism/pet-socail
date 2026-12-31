import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../auth/presentation/widgets/auth_scaffold.dart';
import '../../../auth/presentation/widgets/form_action.dart';
import '../../../auth/presentation/widgets/password_field.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/form_page.dart';

class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage> with FormAction {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasPassword = ref.watch(meProvider)?.hasPassword ?? true;
    return FormPage(
      title: l10n.deleteTitle,
      button: ListenableBuilder(
        listenable: _password,
        builder: (_, _) => AppButton(
          label: l10n.deleteButton,
          kind: AppButtonKind.danger,
          loading: busy,
          onPressed: hasPassword && _password.text.isEmpty
              ? null
              // The router leaves this page after the logout.
              : () => submit(
                  () => ref
                      .read(sessionProvider.notifier)
                      .requestDeletion(hasPassword ? _password.text : null),
                ),
        ),
      ),
      children: [
        Text(l10n.deleteBody),
        if (hasPassword) PasswordField(label: l10n.password, controller: _password),
        FormMessage(message),
      ],
    );
  }
}
