import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_text_field.dart';

/// A password input with a button to show the text.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.label,
    required this.controller,
    this.isNew = false,
    this.hint,
    this.errorText,
    this.textInputAction,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;

  /// Lets a password manager suggest a new one.
  final bool isNew;
  final String? hint;
  final String? errorText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppTextField(
      label: widget.label,
      controller: widget.controller,
      hint: widget.hint,
      errorText: widget.errorText,
      obscureText: _hidden,
      maxLength: 128,
      autofillHints: [widget.isNew ? AutofillHints.newPassword : AutofillHints.password],
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted,
      suffixIcon: IconButton(
        tooltip: _hidden ? l10n.passwordShow : l10n.passwordHide,
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(_hidden ? Iconsax.eye_slash_copy : Iconsax.eye_copy),
      ),
    );
  }
}
