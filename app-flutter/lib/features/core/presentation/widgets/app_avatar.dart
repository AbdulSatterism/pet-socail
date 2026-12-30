import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/constants/color_constants.dart';

/// A round picture with a paw while there is no image or it cannot load.
class AppAvatar extends StatelessWidget {
  const AppAvatar({required this.name, this.imageUrl, this.size = 40, super.key});

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: AppColors.primary100,
      child: Icon(Iconsax.pet, size: size * 0.5, color: AppColors.primary),
    );
    final url = imageUrl;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();

    return Semantics(
      image: true,
      label: name,
      child: ExcludeSemantics(
        child: ClipOval(
          child: SizedBox.square(
            dimension: size,
            child: url == null
                ? placeholder
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    cacheWidth: pixels,
                    errorBuilder: (_, _, _) => placeholder,
                  ),
          ),
        ),
      ),
    );
  }
}
