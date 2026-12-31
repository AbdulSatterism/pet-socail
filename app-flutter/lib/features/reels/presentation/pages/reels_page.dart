import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/router/routes.dart';
import '../widgets/reel_feed.dart';

/// The Reels tab: full-screen vertical videos with a see-through top bar.
class ReelsPage extends StatelessWidget {
  const ReelsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget icon(IconData icon, String label, String route) => IconButton(
      tooltip: label,
      onPressed: () => context.push(route),
      icon: Icon(icon, color: Colors.white, shadows: const [Shadow(blurRadius: 8)]),
    );
    return ReelFeed(
      path: '/reels',
      onTop: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            const SizedBox(width: 8),
            const Text(
              'BarkSocial',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                shadows: [Shadow(blurRadius: 8)],
              ),
            ),
            const Spacer(),
            icon(Iconsax.video_add_copy, l10n.reelNew, Routes.newReel),
            icon(Iconsax.messages_2_copy, l10n.messages, Routes.messages),
            icon(Iconsax.search_normal_copy, l10n.search, Routes.search),
            icon(Iconsax.notification_copy, l10n.notifications, Routes.notifications),
          ],
        ),
      ),
    );
  }
}
