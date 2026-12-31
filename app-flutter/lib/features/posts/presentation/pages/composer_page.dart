import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../auth/presentation/widgets/auth_scaffold.dart';
import '../../../auth/presentation/widgets/form_action.dart';
import '../../../auth/presentation/widgets/select_field.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_picture.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../data/models.dart';
import '../providers/posts.dart';
import '../providers/publisher.dart';

/// Shared with the story page. Tests replace it, because they have no phone.
ImagePicker postPicker = ImagePicker();

/// A new post, or the text and audience of an existing one.
class ComposerPage extends ConsumerStatefulWidget {
  const ComposerPage({this.post, super.key});

  final Post? post;

  @override
  ConsumerState<ComposerPage> createState() => _ComposerPageState();
}

class _ComposerPageState extends ConsumerState<ComposerPage> with FormAction {
  static const _maxPictures = 10;

  late final _text = TextEditingController(text: widget.post?.caption);
  late Audience _audience = widget.post?.audience ?? Audience.everyone;
  late bool _comments = !(widget.post?.commentsLocked ?? false);
  var _pictures = <XFile>[];
  bool _leaving = false;

  Post? get _post => widget.post;

  bool get _isEmpty =>
      _text.text.trim().isEmpty && _pictures.isEmpty && (_post?.pictures.isEmpty ?? true);

  bool get _changed => _post == null
      ? !_isEmpty
      : _text.text.trim() != (_post!.caption ?? '') ||
            _audience != _post!.audience ||
            _comments == _post!.commentsLocked;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _leave() {
    setState(() => _leaving = true);
    // The page may only close after it has been built with `_leaving`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  Future<void> _askToLeave() async {
    final l10n = AppLocalizations.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    final sure = await askFirst(
      context,
      title: l10n.discardTitle,
      action: l10n.discard,
      cancel: l10n.keepEditing,
    );
    if (sure && mounted) _leave();
  }

  Future<void> _add(ImageSource source) async {
    final free = _maxPictures - _pictures.length;
    try {
      final List<XFile> chosen;
      if (source == ImageSource.camera || free == 1) {
        final one = await postPicker.pickImage(
          source: source,
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 88,
          requestFullMetadata: false,
        );
        chosen = [?one];
      } else {
        chosen = await postPicker.pickMultiImage(
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 88,
          limit: free,
          requestFullMetadata: false,
        );
      }
      // Some phones ignore the limit.
      if (mounted) setState(() => _pictures = [..._pictures, ...chosen.take(free)]);
    } on PlatformException {
      if (mounted) showNotice(context, AppLocalizations.of(context).errorUnknown);
    }
  }

  Future<void> _save() async {
    final caption = _text.text.trim();
    final post = _post;
    if (post == null) {
      ref
          .read(publisherProvider.notifier)
          .start(pictures: _pictures, isStory: false, caption: caption, audience: _audience);
      return _leave();
    }
    final saved = await submit(
      () => ref.read(postStoreProvider.notifier).edit(post.id, {
        'caption': caption,
        'visibility': _audience.code,
        'commentsLocked': !_comments,
      }),
    );
    if (saved && mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final me = ref.watch(meProvider)?.active;
    return ListenableBuilder(
      listenable: _text,
      builder: (context, _) => PopScope(
        canPop: _leaving || !_changed,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _askToLeave();
        },
        child: Scaffold(
          appBar: AppBar(
            centerTitle: true,
            leading: CloseButton(onPressed: () => Navigator.of(context).maybePop()),
            title: Text(_post == null ? l10n.postNew : l10n.postEdit),
            titleTextStyle: text.titleMedium,
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (me != null)
                        Row(
                          spacing: 10,
                          children: [
                            AppAvatar(name: me.name, imageUrl: me.avatarUrl),
                            Expanded(child: Text(me.name, style: text.titleSmall)),
                          ],
                        ),
                      TextField(
                        controller: _text,
                        autofocus: _post == null,
                        minLines: 4,
                        maxLines: null,
                        maxLength: 2200,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: l10n.postHint,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          counterText: _text.text.length > 2000 ? null : '',
                        ),
                      ),
                      if (_post?.pictures case final pictures?)
                        _Row(
                          children: [
                            for (final picture in pictures)
                              AppPicture(picture.thumbUrl, width: 96),
                          ],
                        )
                      else
                        _Row(
                          children: [
                            for (final (i, file) in _pictures.indexed)
                              Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.file(
                                    File(file.path),
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                    errorBuilder: (_, _, _) =>
                                        const ColoredBox(color: AppColors.field),
                                  ),
                                  Align(
                                    alignment: Alignment.topRight,
                                    child: IconButton(
                                      tooltip: l10n.pictureRemove(i + 1),
                                      onPressed: () => setState(
                                        () => _pictures = [..._pictures]..removeAt(i),
                                      ),
                                      icon: const Icon(
                                        Iconsax.close_circle,
                                        color: Colors.white,
                                        shadows: [Shadow(blurRadius: 6)],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      const SizedBox(height: 16),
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
                      if (_post != null)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.commentsAllowed),
                          value: _comments,
                          onChanged: (value) => setState(() => _comments = value),
                        ),
                      const SizedBox(height: 8),
                      FormMessage(message),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.field),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                  child: Row(
                    children: [
                      if (_post == null) ...[
                        IconButton(
                          tooltip: l10n.photoCamera,
                          onPressed: _pictures.length < _maxPictures
                              ? () => _add(ImageSource.camera)
                              : null,
                          icon: const Icon(Iconsax.camera_copy),
                        ),
                        IconButton(
                          tooltip: l10n.picturesAdd,
                          onPressed: _pictures.length < _maxPictures
                              ? () => _add(ImageSource.gallery)
                              : null,
                          icon: const Icon(Iconsax.gallery_copy),
                        ),
                        if (_pictures.isNotEmpty)
                          Flexible(
                            child: Text(
                              l10n.picturesMax(_pictures.length),
                              style: text.bodySmall,
                            ),
                          ),
                      ],
                      const Spacer(),
                      SizedBox(
                        width: 130,
                        child: AppButton(
                          label: _post == null ? l10n.postPublish : l10n.save,
                          loading: busy,
                          onPressed: _isEmpty || !_changed ? null : _save,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => children.isEmpty
      ? const SizedBox.shrink()
      : SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(dimension: 112, child: children[i]),
            ),
          ),
        );
}
