import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_text_field.dart';
import '../../data/auth_api.dart';
import '../../data/models.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';
import '../widgets/photo_picker.dart';
import '../widgets/select_field.dart';
import '../widgets/setup_scaffold.dart';

class PetSetupPage extends ConsumerStatefulWidget {
  const PetSetupPage({super.key});

  @override
  ConsumerState<PetSetupPage> createState() => _PetSetupPageState();
}

class _PetSetupPageState extends ConsumerState<PetSetupPage> with FormAction {
  late final _photo = PhotoController(ref.read(authApiProvider));
  final _name = TextEditingController();
  final _breed = TextEditingController();
  final _bio = TextEditingController();
  Species? _species;
  PetGender? _gender;
  DateTime? _birthDate;
  bool _checked = false;

  @override
  void dispose() {
    _photo.dispose();
    _name.dispose();
    _breed.dispose();
    _bio.dispose();
    super.dispose();
  }

  String? get _birthDay => _birthDate?.toIso8601String().substring(0, 10);

  Future<void> _save() async {
    setState(() => _checked = true);
    final name = _name.text.trim();
    if (name.isEmpty || _species == null) return;
    // The router opens Home when the pet is saved.
    await submit(
      () => ref.read(sessionProvider.notifier).addPet({
        'name': name,
        'species': _species!.code,
        'breed': _breed.text.trim(),
        'bio': _bio.text.trim(),
        'gender': ?_gender?.code,
        'birthDate': ?_birthDay,
        'avatarMediaId': ?_photo.mediaId,
      }),
    );
  }

  Future<void> _pickBirthDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(now.year - 60),
      lastDate: now,
    );
    if (chosen != null && mounted) setState(() => _birthDate = chosen);
  }

  Widget _chips<T>({
    required String label,
    required List<T> values,
    required T? selected,
    required String Function(T) nameOf,
    required void Function(T, bool) onSelected,
    String? errorText,
  }) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(label, style: text.titleSmall),
        Wrap(
          spacing: 8,
          children: [
            for (final value in values)
              ChoiceChip(
                label: Text(nameOf(value)),
                selected: value == selected,
                showCheckmark: false,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: value == selected ? AppColors.primary : AppColors.buttonSecondary,
                  ),
                ),
                backgroundColor: AppColors.surface,
                selectedColor: AppColors.primary100,
                onSelected: (on) => setState(() => onSelected(value, on)),
              ),
          ],
        ),
        if (errorText != null)
          Text(errorText, style: text.bodySmall?.copyWith(color: AppColors.danger)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SetupScaffold(
      title: l10n.petSetupTitle,
      step: 2,
      button: ListenableBuilder(
        listenable: _photo,
        builder: (_, _) => AppButton(
          label: l10n.petFinish,
          loading: busy,
          onPressed: _photo.uploading ? null : _save,
        ),
      ),
      children: [
        PhotoPicker(label: l10n.petPhoto, controller: _photo),
        AppTextField(
          label: l10n.petName,
          hint: l10n.petNameHint,
          controller: _name,
          maxLength: 50,
          errorText: _checked && _name.text.trim().isEmpty ? l10n.petNameInvalid : null,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
        ),
        _chips(
          label: l10n.species,
          values: Species.values,
          selected: _species,
          nameOf: (s) => '${l10n.speciesName(s.code)} ${s.emoji}',
          onSelected: (value, _) => _species = value,
          errorText: _checked && _species == null ? l10n.speciesInvalid : null,
        ),
        AppTextField(
          label: l10n.breed,
          hint: l10n.breedHint,
          controller: _breed,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
        ),
        _chips(
          label: l10n.gender,
          values: PetGender.values,
          selected: _gender,
          nameOf: (g) => l10n.genderName(g.code),
          onSelected: (value, on) => _gender = on ? value : null,
        ),
        SelectField(
          label: l10n.birthDate,
          hint: l10n.birthDateHint,
          value: switch (_birthDate) {
            final date? => MaterialLocalizations.of(context).formatMediumDate(date),
            null => null,
          },
          icon: Iconsax.calendar_1_copy,
          onTap: _pickBirthDate,
        ),
        AppTextField(
          label: l10n.petBio,
          hint: l10n.petBioHint,
          controller: _bio,
          maxLines: 4,
          maxLength: 300,
          textCapitalization: TextCapitalization.sentences,
        ),
        FormMessage(message),
      ],
    );
  }
}
