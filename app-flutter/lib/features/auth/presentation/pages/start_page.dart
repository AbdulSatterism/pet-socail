import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/router/routes.dart';
import '../../../core/services/api_exception.dart';
import '../../data/models.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';

/// Choice between Google and email.
class StartPage extends ConsumerStatefulWidget {
  const StartPage({super.key});

  @override
  ConsumerState<StartPage> createState() => _StartPageState();
}

class _StartPageState extends ConsumerState<StartPage> with FormAction {
  static bool _googleReady = false;

  Future<void> _google() async {
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(serverClientId: Env.googleClientId);
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const ApiException('GOOGLE_TOKEN_INVALID');
      await ref.read(sessionProvider.notifier).googleLogin(idToken);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return;
      throw const ApiException('GOOGLE_TOKEN_INVALID');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reason = switch (ref.watch(sessionProvider).value) {
      SignedOut(:final reason) => reason,
      _ => null,
    };
    final byChoice = reason == Session.deletionRequested;
    final notice = byChoice
        ? l10n.noticeDeletion
        : reason == null
        ? null
        : apiErrorText(l10n, ApiException(reason));
    return AuthScaffold(
      title: l10n.signUp,
      subtitle: AuthLink(
        question: l10n.haveAccount,
        link: l10n.logIn,
        onTap: () => context.go(Routes.login),
      ),
      children: [
        FormMessage(message ?? notice, isError: message != null || !byChoice),
        if (Env.googleClientId.isNotEmpty) ...[
          AppButton(
            label: l10n.continueWithGoogle,
            kind: AppButtonKind.secondary,
            loading: busy,
            onPressed: () => submit(_google),
          ),
          const SizedBox(height: 8),
          Text(l10n.googleAgreement, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
        ],
        AppButton(
          label: l10n.continueWithEmail,
          onPressed: () => context.go(Routes.email(CodeFlow.signUp)),
        ),
      ],
    );
  }
}
