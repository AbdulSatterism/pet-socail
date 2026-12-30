import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../data/auth_api.dart';
import 'select_field.dart';

/// Holds the picture of a form. The upload starts as soon as one is chosen.
class PhotoController extends ChangeNotifier {
  PhotoController(this._api);

  final AuthApi _api;
  bool _disposed = false;

  Uint8List? preview;
  String? mediaId;
  bool uploading = false;
  bool failed = false;

  Future<void> use(XFile file) async {
    final bytes = await file.readAsBytes();
    if (_disposed) return;
    preview = bytes;
    mediaId = null;
    failed = false;
    uploading = true;
    notifyListeners();
    String? id;
    try {
      id = await _api.uploadImage(bytes);
    } on Exception {
      id = null;
    }
    // A newer picture may have replaced this one.
    if (_disposed || preview != bytes) return;
    mediaId = id;
    failed = id == null;
    uploading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class PhotoPicker extends ConsumerStatefulWidget {
  const PhotoPicker({required this.label, required this.controller, this.currentUrl, super.key});

  final String label;
  final PhotoController controller;

  /// A picture saved earlier.
  final String? currentUrl;

  @override
  ConsumerState<PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends ConsumerState<PhotoPicker> {
  static final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform == TargetPlatform.android) unawaited(_restore());
  }

  /// Android may stop the app while the camera is open and return the picture here.
  Future<void> _restore() async {
    try {
      final lost = await _picker.retrieveLostData();
      if (lost.files case [final file, ...] when mounted) await widget.controller.use(file);
    } on PlatformException {
      // There was nothing to restore.
    } on MissingPluginException {
      // Widget tests have no plugin.
    }
  }

  Future<void> _choose() async {
    final l10n = AppLocalizations.of(context);
    final source = await showOptions(
      context,
      title: widget.label,
      options: const [ImageSource.camera, ImageSource.gallery],
      nameOf: (source) =>
          source == ImageSource.camera ? l10n.photoCamera : l10n.photoGallery,
    );
    if (source == null) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (file != null && mounted) await widget.controller.use(file);
    } on PlatformException {
      // The user refused access to the camera or photos.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.errorUnknown)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    const size = 140.0;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final PhotoController(:preview, :uploading, :failed) = widget.controller;
        final ImageProvider? image = preview != null
            ? ResizeImage(MemoryImage(preview), width: 420)
            : widget.currentUrl != null
            ? NetworkImage(widget.currentUrl!)
            : null;
        final status = uploading
            ? l10n.photoUploading
            : failed
            ? l10n.photoFailed
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(widget.label, style: text.titleSmall),
            Center(
              child: Semantics(
                button: true,
                label: widget.label,
                excludeSemantics: true,
                onTap: _choose,
                child: InkWell(
                  onTap: _choose,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: size,
                    height: size,
                    clipBehavior: Clip.antiAlias,
                    foregroundDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: failed ? AppColors.danger : AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.field,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (image == null)
                          const Icon(Iconsax.gallery_add, size: 32, color: AppColors.primary)
                        else
                          Image(
                            image: image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Iconsax.gallery_add, color: AppColors.primary),
                          ),
                        if (uploading)
                          const ColoredBox(
                            color: Color(0x80FFFFFF),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (status != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  status,
                  textAlign: TextAlign.center,
                  style: text.bodySmall?.copyWith(color: failed ? AppColors.danger : null),
                ),
              ),
          ],
        );
      },
    );
  }
}
