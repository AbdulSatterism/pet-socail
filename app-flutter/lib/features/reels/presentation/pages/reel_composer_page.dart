import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/widgets/select_field.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../posts/data/models.dart';
import '../providers/reels.dart';

/// Shared so tests can replace it, because they have no phone.
ImagePicker reelPicker = ImagePicker();

const _maxSeconds = 60;

/// Pick a video, choose a cover frame, write a caption, then upload with progress.
class ReelComposerPage extends ConsumerStatefulWidget {
  const ReelComposerPage({super.key});

  @override
  ConsumerState<ReelComposerPage> createState() => _ReelComposerPageState();
}

class _ReelComposerPageState extends ConsumerState<ReelComposerPage> {
  final _text = TextEditingController();
  Audience _audience = Audience.everyone;
  XFile? _file;
  VideoPlayerController? _controller;
  Duration _duration = Duration.zero;
  int _coverMs = 0;
  bool _loading = false;
  String? _uploadId;

  @override
  void dispose() {
    _text.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _loading = true);
    try {
      final file = await reelPicker.pickVideo(
        source: source,
        maxDuration: const Duration(seconds: _maxSeconds),
      );
      if (file == null) return;
      final controller = VideoPlayerController.file(File(file.path));
      await controller.initialize();
      final duration = controller.value.duration;
      // A video longer than a minute is refused before any upload starts.
      if (duration.inSeconds > _maxSeconds) {
        await controller.dispose();
        if (mounted) showNotice(context, l10n.reelTooLong(_maxSeconds));
        return;
      }
      await controller.setLooping(false);
      await controller.seekTo(Duration.zero);
      await _controller?.dispose();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _file = file;
        _controller = controller;
        _duration = duration;
        _coverMs = 0;
      });
    } on PlatformException {
      if (mounted) showNotice(context, l10n.errorUnknown);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scrub(double ms) async {
    setState(() => _coverMs = ms.round());
    await _controller?.seekTo(Duration(milliseconds: _coverMs));
  }

  void _share() {
    final file = _file;
    if (file == null) return;
    final id = ref.read(reelUploaderProvider.notifier).start(
      file: file,
      caption: _text.text.trim(),
      audience: _audience,
      coverMs: _coverMs,
    );
    setState(() => _uploadId = id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_uploadId case final id?) return _Progress(id: id);

    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(l10n.reelNew),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AspectRatio(
              aspectRatio: 9 / 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: controller != null && controller.value.isInitialized
                      ? FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(
                            width: controller.value.size.width,
                            height: controller.value.size.height,
                            child: VideoPlayer(controller),
                          ),
                        )
                      : Center(
                          child: _loading
                              ? const CircularProgressIndicator(color: Colors.white70)
                              : const Icon(Iconsax.video, color: Colors.white38, size: 56),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (controller == null)
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: l10n.reelFromGallery,
                      kind: AppButtonKind.secondary,
                      onPressed: _loading ? null : () => _pick(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: l10n.reelRecord,
                      kind: AppButtonKind.secondary,
                      onPressed: _loading ? null : () => _pick(ImageSource.camera),
                    ),
                  ),
                ],
              )
            else ...[
              Text(l10n.reelCover, style: Theme.of(context).textTheme.titleSmall),
              Slider(
                value: _coverMs.toDouble().clamp(0, _duration.inMilliseconds.toDouble()),
                max: _duration.inMilliseconds.toDouble().clamp(1, double.infinity),
                onChanged: _scrub,
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _text,
                minLines: 2,
                maxLines: null,
                maxLength: 2200,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: l10n.postHint),
              ),
              const SizedBox(height: 8),
              SelectField(
                label: l10n.audience,
                hint: '',
                value: l10n.audienceName(_audience.code),
                onTap: () async {
                  final chosen = await showOptions(
                    context,
                    title: l10n.audience,
                    options: Audience.values,
                    nameOf: (a) => l10n.audienceName(a.code),
                  );
                  if (chosen != null && mounted) setState(() => _audience = chosen);
                },
              ),
              const SizedBox(height: 16),
              AppButton(label: l10n.reelShare, onPressed: _share),
            ],
          ],
        ),
      ),
    );
  }
}

/// After "Share": the upload runs in the background; this follows it to the end.
class _Progress extends ConsumerWidget {
  const _Progress({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final uploads = ref.watch(reelUploaderProvider);
    final upload = uploads.where((u) => u.id == id).firstOrNull;

    // Gone from the list means it published; the reel is now on the profile.
    if (upload == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.pop();
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reelNew)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (upload.state == ReelState.failed) ...[
              const Icon(Iconsax.warning_2, size: 48, color: AppColors.danger),
              const SizedBox(height: 16),
              Text(l10n.reelUploadFailed, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              AppButton(
                label: l10n.retry,
                onPressed: () => ref.read(reelUploaderProvider.notifier).retry(id),
              ),
              const SizedBox(height: 8),
              AppButton(
                label: l10n.discard,
                kind: AppButtonKind.secondary,
                onPressed: () {
                  ref.read(reelUploaderProvider.notifier).discard(id);
                  context.pop();
                },
              ),
            ] else ...[
              LinearProgressIndicator(
                value: upload.state == ReelState.uploading ? upload.progress : null,
              ),
              const SizedBox(height: 16),
              Text(
                switch (upload.state) {
                  ReelState.uploading => l10n.reelUploading((upload.progress * 100).round()),
                  ReelState.waiting => l10n.uploadWaiting,
                  _ => l10n.reelProcessing,
                },
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              AppButton(
                label: l10n.reelKeepUploading,
                kind: AppButtonKind.secondary,
                onPressed: () => context.pop(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
