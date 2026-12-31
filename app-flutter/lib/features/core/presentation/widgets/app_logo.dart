import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The BarkSocial logo: the orange tile with the white mark, or, [inverted], the
/// mark on a light tile for the orange splash page.
class AppLogo extends StatelessWidget {
  const AppLogo({this.size = 72, this.inverted = false, super.key});

  final double size;

  /// Light tile with the orange mark, for the orange splash page.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'BarkSocial',
      child: SvgPicture.asset(
        inverted ? 'assets/brand/logo_light.svg' : 'assets/brand/logo.svg',
        width: size,
        height: size,
      ),
    );
  }
}
