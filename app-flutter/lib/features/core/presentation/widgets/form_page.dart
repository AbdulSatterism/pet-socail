import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// A page with a back button, scrolling inputs and one button fixed below.
class FormPage extends StatelessWidget {
  const FormPage({
    required this.title,
    required this.children,
    this.button,
    this.actions = const [],
    this.bottom,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final Widget? button;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      titleTextStyle: Theme.of(context).textTheme.titleMedium,
      actions: actions,
      bottom: bottom,
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSizes.sidePadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: children,
              ),
            ),
          ),
          if (button != null)
            Padding(padding: const EdgeInsets.all(AppSizes.sidePadding), child: button),
        ],
      ),
    ),
  );
}
