import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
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
              // A dog and a cat, the face of BarkSocial.
              Expanded(
                child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Image.asset('assets/brand/welcome.webp', fit: BoxFit.contain),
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
