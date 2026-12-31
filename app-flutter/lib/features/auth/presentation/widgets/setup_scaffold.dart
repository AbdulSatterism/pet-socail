import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/form_page.dart';

/// Page of the two-step profile setup, with progress on top.
class SetupScaffold extends StatelessWidget {
  const SetupScaffold({
    required this.title,
    required this.step,
    required this.children,
    required this.button,
    this.action,
    super.key,
  });

  final String title;
  final int step;
  final List<Widget> children;
  final Widget button;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    Widget bar(bool done) => Expanded(
      child: Container(height: 3, color: done ? AppColors.primary : AppColors.buttonSecondary),
    );
    return FormPage(
      title: title,
      button: button,
      actions: [?action],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(19),
        child: Semantics(
          label: AppLocalizations.of(context).stepOf(step),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(spacing: 8, children: [bar(true), bar(step == 2)]),
          ),
        ),
      ),
      children: children,
    );
  }
}
