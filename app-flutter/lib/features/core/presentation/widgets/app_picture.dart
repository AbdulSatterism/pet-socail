import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../data/constants/color_constants.dart';

/// Pictures are kept on the phone, so they do not cost data twice.
class AppPicture extends StatelessWidget {
  const AppPicture(this.url, {this.width, this.fit = BoxFit.cover, this.error, super.key});

  /// Tests replace this, because they have neither network nor storage.
  @visibleForTesting
  static ImageProvider Function(String url) load = CachedNetworkImageProvider.new;

  /// May have no host; then it belongs to the API.
  final String url;

  /// Width on the page. Saves memory when the file is larger.
  final double? width;
  final BoxFit fit;

  /// Shown when the picture cannot load.
  final Widget? error;

  static ImageProvider provider(String url) => load(Env.resolve(url));

  @override
  Widget build(BuildContext context) {
    final image = provider(url);
    final pixels = width == null
        ? null
        : (width! * MediaQuery.devicePixelRatioOf(context)).round();
    return Image(
      image: ResizeImage.resizeIfNeeded(pixels, null, image),
      fit: fit,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, loaded) => loaded || frame != null
          ? child
          : const ColoredBox(color: AppColors.field, child: SizedBox.expand()),
      errorBuilder: (_, _, _) =>
          error ??
          const ColoredBox(
            color: AppColors.field,
            child: Center(child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted)),
          ),
    );
  }
}
