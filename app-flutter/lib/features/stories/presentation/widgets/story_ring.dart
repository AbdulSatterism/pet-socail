import 'package:material_ui/material_ui.dart';

import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';

/// An avatar with an orange ring for something new, or a grey one when all is seen.
class StoryRing extends StatelessWidget {
  const StoryRing({
    required this.name,
    required this.size,
    this.imageUrl,
    this.isNew = false,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final bool isNew;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: isNew ? AppColors.primary : AppColors.buttonSecondary,
        width: 2,
      ),
    ),
    child: AppAvatar(name: name, imageUrl: imageUrl, size: size - 10),
  );
}
