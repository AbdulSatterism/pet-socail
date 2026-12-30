import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_logo.dart';
import '../../../core/theme/app_theme.dart';

/// Picture on top and a white rounded panel at the bottom, as in the sign-up designs.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({required this.title, required this.children, this.subtitle, super.key});

  final String title;
  final Widget? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.primary200,
      body: Stack(
        children: [
          const Positioned.fill(child: _PlaceholderPicture()),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              bottom: false,
              minimum: const EdgeInsets.only(top: 56),
              child: Material(
                color: AppColors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppSizes.sheetRadius),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(header: true, child: Text(title, style: text.titleLarge)),
                        if (subtitle case final subtitle?) ...[
                          const SizedBox(height: 4),
                          subtitle,
                        ],
                        const SizedBox(height: 24),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (context.canPop())
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.heading,
                  ),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => context.pop(),
                  icon: const Icon(Iconsax.arrow_left_2_copy),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Stand-in for the background photo until the owner supplies it.
class _PlaceholderPicture extends StatelessWidget {
  const _PlaceholderPicture();

  @override
  Widget build(BuildContext context) {
    Widget paw(double x, double y, double size, double turn) => Align(
      alignment: Alignment(x, y),
      child: Transform.rotate(
        angle: turn,
        child: Icon(Iconsax.pet, size: size, color: Colors.white54),
      ),
    );
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [AppColors.primary100, AppColors.primary200],
          ),
        ),
        child: Stack(
          children: [
            paw(-0.7, -0.75, 56, -0.4),
            paw(0.75, -0.8, 72, 0.4),
            paw(0.6, -0.35, 44, 0.2),
            paw(-0.8, -0.3, 64, -0.2),
            const Align(alignment: Alignment(0, -0.6), child: AppLogo(size: 88)),
          ],
        ),
      ),
    );
  }
}

/// "Already have an account? Log in"
class AuthLink extends StatelessWidget {
  const AuthLink({required this.question, required this.link, required this.onTap, super.key});

  final String question;
  final String link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(question),
      TextButton(onPressed: onTap, child: Text(link)),
    ],
  );
}

/// An error or notice that screen readers announce.
class FormMessage extends StatelessWidget {
  const FormMessage(this.message, {this.isError = true, super.key});

  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: isError ? AppColors.danger : AppColors.text,
          ),
        ),
      ),
    );
  }
}
