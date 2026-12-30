import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/router/routes.dart';
import '../../data/models.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/code_field.dart';
import '../widgets/form_action.dart';

class CodePage extends ConsumerStatefulWidget {
  const CodePage({required this.draft, super.key});

  final AuthDraft draft;

  @override
  ConsumerState<CodePage> createState() => _CodePageState();
}

class _CodePageState extends ConsumerState<CodePage> with FormAction {
  final _code = TextEditingController();
  final _focus = FocusNode();
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != CodeField.length) return;
    final session = ref.read(sessionProvider.notifier);
    final right = await submit(() => session.checkCode(_code.text));
    if (!mounted) return;
    if (right) {
      context.go(Routes.password);
    } else {
      _code.clear();
      _focus.requestFocus(); // ready for the next try
    }
  }

  Future<void> _resend() async {
    _code.clear();
    final AuthDraft(:flow, :email) = widget.draft;
    await submit(() => ref.read(sessionProvider.notifier).sendCode(flow, email));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wait = widget.draft.resendAt.difference(DateTime.now()).inSeconds;
    final time = '${wait ~/ 60}:${(wait % 60).toString().padLeft(2, '0')}';
    return AuthScaffold(
      title: l10n.codeTitle,
      subtitle: Text(l10n.codeSentTo(widget.draft.email)),
      children: [
        CodeField(controller: _code, focusNode: _focus, onCompleted: _verify),
        const SizedBox(height: 20),
        FormMessage(message),
        ListenableBuilder(
          listenable: _code,
          builder: (_, _) => AppButton(
            label: l10n.codeVerify,
            loading: busy,
            onPressed: _code.text.length == CodeField.length ? _verify : null,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: Center(
            child: wait > 0
                ? Text(l10n.codeResendIn(time), style: Theme.of(context).textTheme.bodySmall)
                : TextButton(onPressed: busy ? null : _resend, child: Text(l10n.codeResend)),
          ),
        ),
      ],
    );
  }
}
