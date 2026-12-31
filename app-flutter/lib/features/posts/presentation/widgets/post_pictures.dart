import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_picture.dart';
import '../../data/models.dart';

/// The pictures of a post, side by side. A double tap gives a paw.
class PostPictures extends StatefulWidget {
  const PostPictures({required this.pictures, required this.onDoubleTap, super.key});

  final List<Picture> pictures;
  final VoidCallback onDoubleTap;

  @override
  State<PostPictures> createState() => _PostPicturesState();
}

class _PostPicturesState extends State<PostPictures> with SingleTickerProviderStateMixin {
  late final _paw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  int _page = 0;

  @override
  void dispose() {
    _paw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pictures = widget.pictures;
    final count = pictures.length;
    // One height for all of them, taken from the first, so the page does not jump.
    final ratio = (pictures.first.width / pictures.first.height).clamp(0.8, 1.91);
    return GestureDetector(
      onDoubleTap: () {
        widget.onDoubleTap();
        _paw.forward(from: 0);
      },
      child: AspectRatio(
        aspectRatio: ratio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              itemCount: count,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) => Semantics(
                image: true,
                label: l10n.pictureOf(index + 1, count),
                child: LayoutBuilder(
                  builder: (_, box) => AppPicture(pictures[index].url, width: box.maxWidth),
                ),
              ),
            ),
            if (count > 1)
              Positioned(
                top: 12,
                right: 12,
                child: ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: const ShapeDecoration(
                      color: Color(0x99000000),
                      shape: StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Text(
                        '${_page + 1}/$count',
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ),
              ),
            IgnorePointer(
              child: FadeTransition(
                opacity: TweenSequence([
                  TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 1),
                  TweenSequenceItem(tween: ConstantTween(1.0), weight: 2),
                  TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 1),
                ]).animate(_paw),
                child: const Icon(Iconsax.pet, size: 96, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
