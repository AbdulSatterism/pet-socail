import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/constants/color_constants.dart';
import '../../router/routes.dart';

/// The five main tabs. Each tab keeps its own page stack.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    BottomNavigationBarItem tab(IconData icon, IconData active, String label) =>
        BottomNavigationBarItem(
          icon: Icon(icon),
          activeIcon: Icon(active),
          label: label,
          tooltip: label,
        );

    return Scaffold(
      body: shell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: shell.currentIndex,
        // Tapping the open tab goes back to its first page.
        onTap: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
        items: [
          tab(Iconsax.home_2_copy, Iconsax.home_2, l10n.tabHome),
          tab(Iconsax.calendar_1_copy, Iconsax.calendar_1, l10n.tabEvents),
          tab(Iconsax.pet_copy, Iconsax.pet, l10n.tabPetHub),
          tab(Iconsax.video_square_copy, Iconsax.video_square, l10n.tabReels),
          tab(Iconsax.profile_circle_copy, Iconsax.profile_circle, l10n.tabProfile),
        ],
      ),
    );
  }
}

/// App bar and soft background shared by the main tabs.
class TabScaffold extends StatelessWidget {
  const TabScaffold({required this.body, this.title, this.actions = const [], super.key});

  final Widget body;

  /// In place of the app name.
  final Widget? title;

  /// After the search button.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: title ?? const Text('BarkSocial'),
        titleSpacing: title == null ? null : 4,
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).search,
            onPressed: () => context.push(Routes.search),
            icon: const Icon(Iconsax.search_normal_copy),
          ),
          ...actions,
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.backgroundTop, AppColors.backgroundBottom],
          ),
        ),
        child: SizedBox.expand(child: body),
      ),
    );
  }
}
