import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_sheet.dart';

/// Looks like a text input and opens something to choose from.
class SelectField extends StatelessWidget {
  const SelectField({
    required this.label,
    required this.hint,
    required this.onTap,
    this.value,
    this.errorText,
    this.icon = Iconsax.arrow_down_1_copy,
    super.key,
  });

  final String label;
  final String hint;
  final String? value;
  final String? errorText;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(child: Text(label, style: text.titleSmall)),
        Semantics(
          button: true,
          label: label,
          value: value ?? hint,
          excludeSemantics: true,
          onTap: onTap,
          child: InkWell(
            onTap: onTap,
            child: InputDecorator(
              isEmpty: value == null,
              decoration: InputDecoration(
                hintText: hint,
                errorText: errorText,
                suffixIcon: Icon(icon, color: AppColors.textMuted),
              ),
              child: value == null ? null : Text(value!, style: text.bodyLarge),
            ),
          ),
        ),
      ],
    );
  }
}

/// A sheet with one row per option. Returns the chosen one.
Future<T?> showOptions<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required String Function(T) nameOf,
}) {
  // Otherwise the keyboard comes back after the sheet and hides the next field.
  FocusManager.instance.primaryFocus?.unfocus();
  return showAppSheet<T>(
    context,
    title: title,
    builder: (context) => Column(
      children: [
        for (final option in options)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(nameOf(option)),
            onTap: () => Navigator.of(context).pop(option),
          ),
      ],
    ),
  );
}
