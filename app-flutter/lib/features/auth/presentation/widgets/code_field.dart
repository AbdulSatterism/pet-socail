import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/theme/app_theme.dart';

/// Six boxes over one invisible input, so paste and code autofill keep working.
class CodeField extends StatefulWidget {
  const CodeField({
    required this.controller,
    required this.focusNode,
    required this.onCompleted,
    super.key,
  });

  static const length = 6;

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onCompleted;

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  FocusNode get _focus => widget.focusNode;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focus]),
              builder: (context, _) => Row(
                spacing: 8,
                children: [for (var i = 0; i < CodeField.length; i++) Expanded(child: _box(i))],
              ),
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: AppLocalizations.of(context).codeLabel,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                autofocus: true,
                showCursor: false,
                enableInteractiveSelection: false,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(CodeField.length),
                ],
                style: const TextStyle(color: Colors.transparent),
                decoration: const InputDecoration(
                  filled: false,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: (value) {
                  if (value.length == CodeField.length) widget.onCompleted();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _box(int index) {
    final text = widget.controller.text;
    final active = _focus.hasFocus && index == text.length.clamp(0, CodeField.length - 1);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.inputRadius),
        border: Border.all(
          color: active ? AppColors.primary : AppColors.buttonSecondary,
          width: active ? 1.5 : 1,
        ),
      ),
      child: Text(
        index < text.length ? text[index] : '',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
  }
}
