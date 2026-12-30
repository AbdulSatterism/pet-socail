import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_logo.dart';
import '../providers/session.dart';

class WelcomePage extends ConsumerWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(alignment: Alignment.centerLeft, child: AppLogo()),
              const SizedBox(height: 20),
              Text(l10n.tagline, style: Theme.of(context).textTheme.headlineSmall),
              // Stand-in for the picture of a dog and a cat.
              const Expanded(
                child: ExcludeSemantics(
                  child: FittedBox(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Icon(Iconsax.pet, size: 200, color: AppColors.primary200),
                    ),
                  ),
                ),
              ),
              AppButton(
                label: l10n.letsGo,
                onPressed: () => ref.read(sessionProvider.notifier).welcomed(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
