import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/router/routes.dart';
import '../../data/models.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';
import '../widgets/password_field.dart';

/// Last step of sign-up and of a password reset.
class PasswordPage extends ConsumerStatefulWidget {
  const PasswordPage({required this.flow, super.key});

  final CodeFlow flow;

  @override
  ConsumerState<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends ConsumerState<PasswordPage> with FormAction {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  bool _checked = false;

  bool get _isSignUp => widget.flow == CodeFlow.signUp;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _checked = true);
    final password = _password.text;
    if (password.length < 8 || password != _confirm.text || (_isSignUp && !_agreed)) return;
    final router = GoRouter.of(context);
    final session = ref.read(sessionProvider.notifier);
    await submit(() async {
      await session.setPassword(password);
      // After sign-up the router moves on by itself.
      if (!_isSignUp) router.go(Routes.loginAfterReset);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthScaffold(
      title: _isSignUp ? l10n.passwordCreate : l10n.passwordNew,
      children: [
        PasswordField(
          label: l10n.password,
          hint: l10n.passwordHint,
          controller: _password,
          isNew: true,
          errorText: _checked && _password.text.length < 8 ? l10n.passwordShort : null,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        PasswordField(
          label: l10n.passwordConfirm,
          controller: _confirm,
          isNew: true,
          errorText: _checked && _confirm.text != _password.text ? l10n.passwordMismatch : null,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        if (_isSignUp)
          CheckboxListTile(
            value: _agreed,
            onChanged: (value) => setState(() => _agreed = value ?? false),
            title: Text(l10n.agreement),
            subtitle: _checked && !_agreed
                ? Text(l10n.agreementNeeded, style: const TextStyle(color: AppColors.danger))
                : null,
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        const SizedBox(height: 12),
        FormMessage(message),
        AppButton(label: l10n.continueLabel, loading: busy, onPressed: _save),
      ],
    );
  }
}
