import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_text_field.dart';
import '../../../core/router/routes.dart';
import '../../data/models.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';

/// Asks for the email and sends a code, for sign-up and for a forgotten password.
class EmailPage extends ConsumerStatefulWidget {
  const EmailPage({required this.flow, super.key});

  final CodeFlow flow;

  @override
  ConsumerState<EmailPage> createState() => _EmailPageState();
}

class _EmailPageState extends ConsumerState<EmailPage> with FormAction {
  final _email = TextEditingController();
  bool _checked = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _checked = true);
    final email = _email.text.trim();
    if (!isEmail(email)) return;
    final sent = await submit(
      () => ref.read(sessionProvider.notifier).sendCode(widget.flow, email),
    );
    if (sent && mounted) context.go(Routes.code);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isSignUp = widget.flow == CodeFlow.signUp;
    return AuthScaffold(
      title: isSignUp ? l10n.signUp : l10n.resetTitle,
      subtitle: isSignUp
          ? AuthLink(
              question: l10n.haveAccount,
              link: l10n.logIn,
              onTap: () => context.go(Routes.login),
            )
          : Text(l10n.resetBody),
      children: [
        AppTextField(
          label: l10n.email,
          hint: l10n.emailHint,
          controller: _email,
          errorText: _checked && !isEmail(_email.text.trim()) ? l10n.emailInvalid : null,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 20),
        FormMessage(message),
        AppButton(label: l10n.continueLabel, loading: busy, onPressed: _send),
      ],
    );
  }
}
