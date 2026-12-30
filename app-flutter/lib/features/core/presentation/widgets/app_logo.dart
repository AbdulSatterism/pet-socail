import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/constants/color_constants.dart';

/// Stand-in logo until the owner supplies the real one.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 72, this.inverted = false, super.key});

  final double size;

  /// Orange on white, for the orange splash page.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = inverted
        ? (Colors.white, AppColors.primary)
        : (AppColors.primary, Colors.white);
    return Semantics(
      image: true,
      label: 'BarkSocial',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.2),
        ),
        child: Icon(Iconsax.pet, size: size * 0.55, color: foreground),
      ),
    );
  }
}
