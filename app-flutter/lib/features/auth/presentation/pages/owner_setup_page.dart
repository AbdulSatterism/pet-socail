import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_text_field.dart';
import '../../../core/presentation/widgets/form_page.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/router/routes.dart';
import '../../data/auth_api.dart';
import '../../data/models.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';
import '../widgets/log_out_button.dart';
import '../widgets/photo_picker.dart';
import '../widgets/select_field.dart';
import '../widgets/setup_scaffold.dart';

/// The owner's details: the first setup step, and later a page in Settings.
class OwnerSetupPage extends ConsumerStatefulWidget {
  const OwnerSetupPage({required this.me, this.editing = false, super.key});

  final Me me;

  /// Opened from Settings in place of the sign-up.
  final bool editing;

  @override
  ConsumerState<OwnerSetupPage> createState() => _OwnerSetupPageState();
}

class _OwnerSetupPageState extends ConsumerState<OwnerSetupPage> with FormAction {
  late final _photo = PhotoController(ref.read(authApiProvider));
  late final _name = TextEditingController(text: widget.me.fullName);
  late final _bio = TextEditingController(text: widget.me.bio);
  late int? _cityId = widget.me.city?.id;
  late int? _areaId = widget.me.area?.id;
  bool _checked = false;

  @override
  void dispose() {
    _photo.dispose();
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save(Place? city) async {
    setState(() => _checked = true);
    final name = _name.text.trim();
    if (name.length < 2 || city == null || (city.areas.isNotEmpty && _areaId == null)) return;
    final saved = await submit(
      () => ref.read(sessionProvider.notifier).saveOwner({
        'fullName': name,
        'cityId': city.id,
        'areaId': ?_areaId,
        'bio': _bio.text.trim(),
        'avatarMediaId': ?_photo.mediaId,
      }),
    );
    if (!saved || !mounted) return;
    if (widget.editing) {
      showNotice(context, AppLocalizations.of(context).saved);
      context.pop();
    } else {
      context.go(Routes.petSetup);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cities = ref.watch(citiesProvider);
    final logOut = TextButton(
      onPressed: () => confirmLogOut(context, ref),
      child: Text(l10n.logOut),
    );

    if (cities.hasError && !cities.hasValue && !cities.isLoading) {
      return Scaffold(
        appBar: AppBar(actions: [if (!widget.editing) logOut]),
        body: ErrorView(error: cities.error!, onRetry: () => ref.invalidate(citiesProvider)),
      );
    }
    final places = cities.value ?? const <Place>[];
    final city = places.where((c) => c.id == _cityId).firstOrNull;
    final area = city?.areas.where((a) => a.id == _areaId).firstOrNull;

    final button = ListenableBuilder(
      listenable: _photo,
      builder: (_, _) => AppButton(
        label: widget.editing ? l10n.save : l10n.next,
        loading: busy || cities.isLoading,
        onPressed: _photo.uploading ? null : () => _save(city),
      ),
    );
    final children = [
      PhotoPicker(
        label: l10n.ownerPhoto,
        controller: _photo,
        currentUrl: Env.resolveOrNull(widget.me.avatarUrl),
      ),
      AppTextField(
        label: l10n.fullName,
        hint: l10n.fullNameHint,
        controller: _name,
        maxLength: 80,
        errorText: _checked && _name.text.trim().length < 2 ? l10n.fullNameInvalid : null,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.name],
      ),
      SelectField(
        label: l10n.city,
        hint: l10n.cityHint,
        value: city?.name,
        errorText: _checked && city == null ? l10n.cityInvalid : null,
        onTap: () async {
          final chosen = await showOptions(
            context,
            title: l10n.city,
            options: places,
            nameOf: (place) => place.name,
          );
          if (chosen == null || chosen.id == _cityId || !mounted) return;
          setState(() {
            _cityId = chosen.id;
            _areaId = null;
          });
        },
      ),
      if (city != null && city.areas.isNotEmpty)
        SelectField(
          label: l10n.area,
          hint: l10n.areaHint,
          value: area?.name,
          errorText: _checked && area == null ? l10n.areaInvalid : null,
          onTap: () async {
            final chosen = await showOptions(
              context,
              title: l10n.area,
              options: city.areas,
              nameOf: (place) => place.name,
            );
            if (chosen != null && mounted) setState(() => _areaId = chosen.id);
          },
        ),
      AppTextField(
        label: l10n.bio,
        hint: l10n.ownerBioHint,
        controller: _bio,
        maxLines: 4,
        maxLength: 300,
        textCapitalization: TextCapitalization.sentences,
      ),
      FormMessage(message),
    ];
    return widget.editing
        ? FormPage(title: l10n.settingsOwner, button: button, children: children)
        : SetupScaffold(
            title: l10n.ownerSetupTitle,
            step: 1,
            action: logOut,
            button: button,
            children: children,
          );
  }
}
