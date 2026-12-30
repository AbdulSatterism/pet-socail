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
import '../widgets/password_field.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({this.passwordChanged = false, super.key});

  /// The user comes from the reset pages.
  final bool passwordChanged;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> with FormAction {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _checked = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    setState(() => _checked = true);
    final email = _email.text.trim();
    if (!isEmail(email) || _password.text.isEmpty) return;
    await submit(() => ref.read(sessionProvider.notifier).logIn(email, _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      title: l10n.logIn,
      subtitle: AuthLink(
        question: l10n.noAccount,
        link: l10n.signUp,
        onTap: () => context.go(Routes.start),
      ),
      children: [
        if (widget.passwordChanged && message == null)
          FormMessage(l10n.passwordChanged, isError: false),
        AutofillGroup(
          child: Column(
            spacing: 16,
            children: [
              AppTextField(
                label: l10n.email,
                hint: l10n.emailHint,
                controller: _email,
                errorText: _checked && !isEmail(_email.text.trim()) ? l10n.emailInvalid : null,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              PasswordField(
                label: l10n.password,
                controller: _password,
                errorText: _checked && _password.text.isEmpty ? l10n.passwordShort : null,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _logIn(),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.go(Routes.email(CodeFlow.reset)),
            child: Text(l10n.passwordForgot),
          ),
        ),
        FormMessage(message),
        AppButton(label: l10n.logIn, loading: busy, onPressed: _logIn),
      ],
    );
  }
}
