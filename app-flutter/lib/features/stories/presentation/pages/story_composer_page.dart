import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_text_field.dart';
import '../../../core/presentation/widgets/form_page.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../posts/presentation/pages/composer_page.dart';
import '../../../posts/presentation/providers/publisher.dart';

/// One picture with a short text, shown for 24 hours.
class StoryComposerPage extends ConsumerStatefulWidget {
  const StoryComposerPage({super.key});

  @override
  ConsumerState<StoryComposerPage> createState() => _StoryComposerPageState();
}

class _StoryComposerPageState extends ConsumerState<StoryComposerPage> {
  final _caption = TextEditingController();
  XFile? _picture;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await postPicker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 88,
        requestFullMetadata: false,
      );
      if (file != null && mounted) setState(() => _picture = file);
    } on PlatformException {
      if (mounted) showNotice(context, AppLocalizations.of(context).errorUnknown);
    }
  }

  void _share() {
    ref
        .read(publisherProvider.notifier)
        .start(pictures: [_picture!], isStory: true, caption: _caption.text.trim());
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picture = _picture;
    return FormPage(
      title: l10n.storyNew,
      button: AppButton(label: l10n.storyShare, onPressed: picture == null ? null : _share),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: ColoredBox(
            color: picture == null ? AppColors.field : Colors.black,
            child: SizedBox(
              height: 380,
              child: picture == null
                  ? const Icon(Iconsax.gallery_add, size: 48, color: AppColors.primary)
                  : Image.file(
                      File(picture.path),
                      fit: BoxFit.contain,
                      cacheWidth: 1080,
                      errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.field),
                    ),
            ),
          ),
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: AppButton(
                label: l10n.photoCamera,
                kind: AppButtonKind.secondary,
                onPressed: () => _pick(ImageSource.camera),
              ),
            ),
            Expanded(
              child: AppButton(
                label: l10n.photoGallery,
                kind: AppButtonKind.secondary,
                onPressed: () => _pick(ImageSource.gallery),
              ),
            ),
          ],
        ),
        AppTextField(
          label: l10n.storyCaption,
          controller: _caption,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}
