import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/auth_api.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/widgets/photo_picker.dart';
import '../../../auth/presentation/widgets/select_field.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_text_field.dart';

/// Values of the pet and page form, for a new profile or an existing one.
class ProfileFormController extends ChangeNotifier {
  ProfileFormController(AuthApi api, {required this.isPage, OwnProfile? profile})
    : photo = PhotoController(api),
      name = TextEditingController(text: profile?.name),
      breed = TextEditingController(text: profile?.breed),
      bio = TextEditingController(text: profile?.bio),
      species = Species.values.where((s) => s.code == profile?.species).firstOrNull,
      gender = PetGender.values.where((g) => g.code == profile?.gender).firstOrNull,
      category = PageCategory.values.where((c) => c.code == profile?.category).firstOrNull,
      birthDate = DateTime.tryParse(profile?.birthDate ?? ''),
      traits = [...?profile?.traits],
      avatarUrl = profile?.avatarUrl,
      _isNew = profile == null {
    photo.addListener(notifyListeners);
  }

  static const maxTraits = 8;

  final bool isPage;
  final bool _isNew;
  final String? avatarUrl;
  final PhotoController photo;
  final TextEditingController name;
  final TextEditingController breed;
  final TextEditingController bio;
  final trait = TextEditingController();
  Species? species;
  PetGender? gender;
  PageCategory? category;
  DateTime? birthDate;
  List<String> traits;

  /// Errors show after the first try to save.
  bool checked = false;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void addTrait() {
    final value = trait.text.trim();
    if (value.isEmpty || traits.length >= maxTraits) return;
    update(() {
      if (!traits.contains(value)) traits = [...traits, value];
      trait.clear();
    });
  }

  /// The fields for the API, or null when something is missing.
  Json? read() {
    addTrait(); // text that was typed but not added yet
    update(() => checked = true);
    final cleanName = name.text.trim();
    if (cleanName.isEmpty || (isPage ? category == null : species == null)) return null;
    // A new profile leaves empty fields out; an existing one sends null to clear them.
    final birthDay = birthDate?.toIso8601String().substring(0, 10);
    return {
      'name': cleanName,
      'bio': bio.text.trim(),
      'avatarMediaId': ?photo.mediaId,
      if (isPage)
        'pageCategory': category!.code
      else ...{
        'species': species!.code,
        'breed': breed.text.trim(),
        'traits': traits,
        if (gender != null || !_isNew) 'gender': gender?.code,
        if (birthDay != null || !_isNew) 'birthDate': birthDay,
      },
    };
  }

  @override
  void dispose() {
    photo.dispose();
    for (final field in [name, breed, bio, trait]) {
      field.dispose();
    }
    super.dispose();
  }
}

/// The inputs of a pet or a page.
class ProfileFields extends StatelessWidget {
  const ProfileFields({required this.form, super.key});

  final ProfileFormController form;

  Future<void> _pickBirthDate(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      initialDate: form.birthDate ?? now,
      firstDate: DateTime(now.year - 60),
      lastDate: now,
    );
    if (chosen != null && context.mounted) form.update(() => form.birthDate = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) {
        final nameMissing = form.checked && form.name.text.trim().isEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            PhotoPicker(
              label: form.isPage ? l10n.pagePhoto : l10n.petPhoto,
              controller: form.photo,
              currentUrl: Env.resolveOrNull(form.avatarUrl),
            ),
            AppTextField(
              label: form.isPage ? l10n.pageName : l10n.petName,
              hint: form.isPage ? l10n.pageNameHint : l10n.petNameHint,
              controller: form.name,
              maxLength: 50,
              errorText: nameMissing
                  ? (form.isPage ? l10n.pageNameInvalid : l10n.petNameInvalid)
                  : null,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
            ),
            if (form.isPage) _category(context) else ..._petFields(context),
            AppTextField(
              label: form.isPage ? l10n.pageBio : l10n.petBio,
              hint: form.isPage ? l10n.pageBioHint : l10n.petBioHint,
              controller: form.bio,
              maxLines: 4,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        );
      },
    );
  }

  Widget _category(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SelectField(
      label: l10n.category,
      hint: l10n.categoryHint,
      value: form.category == null ? null : l10n.categoryName(form.category!.code),
      errorText: form.checked && form.category == null ? l10n.categoryInvalid : null,
      onTap: () async {
        final chosen = await showOptions(
          context,
          title: l10n.category,
          options: PageCategory.values,
          nameOf: (c) => l10n.categoryName(c.code),
        );
        if (chosen != null && context.mounted) form.update(() => form.category = chosen);
      },
    );
  }

  List<Widget> _petFields(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      _ChipChoice(
        label: l10n.species,
        values: Species.values,
        selected: form.species,
        nameOf: (s) => '${l10n.speciesName(s.code)} ${s.emoji}',
        onSelected: (value, _) => form.update(() => form.species = value),
        errorText: form.checked && form.species == null ? l10n.speciesInvalid : null,
      ),
      AppTextField(
        label: l10n.breed,
        hint: l10n.breedHint,
        controller: form.breed,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
      ),
      _ChipChoice(
        label: l10n.gender,
        values: PetGender.values,
        selected: form.gender,
        nameOf: (g) => l10n.genderName(g.code),
        onSelected: (value, on) => form.update(() => form.gender = on ? value : null),
      ),
      SelectField(
        label: l10n.birthDate,
        hint: l10n.birthDateHint,
        value: form.birthDate == null
            ? null
            : MaterialLocalizations.of(context).formatMediumDate(form.birthDate!),
        icon: Iconsax.calendar_1_copy,
        onTap: () => _pickBirthDate(context),
      ),
      if (form.birthDate != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => form.update(() => form.birthDate = null),
            child: Text(l10n.birthDateClear),
          ),
        ),
      if (form.traits.isNotEmpty)
        Wrap(
          spacing: 8,
          children: [
            for (final trait in form.traits)
              InputChip(
                label: Text(trait),
                backgroundColor: AppColors.primary100,
                deleteButtonTooltipMessage: l10n.traitRemove(trait),
                onDeleted: () => form.update(
                  () => form.traits = [...form.traits.where((t) => t != trait)],
                ),
              ),
          ],
        ),
      if (form.traits.length < ProfileFormController.maxTraits)
        AppTextField(
          label: l10n.traits,
          hint: l10n.traitsHint,
          controller: form.trait,
          maxLength: 40,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => form.addTrait(),
          suffixIcon: IconButton(
            tooltip: l10n.traitsAdd,
            onPressed: form.addTrait,
            icon: const Icon(Iconsax.add_circle_copy),
          ),
        ),
    ];
  }
}

class _ChipChoice<T> extends StatelessWidget {
  const _ChipChoice({
    required this.label,
    required this.values,
    required this.selected,
    required this.nameOf,
    required this.onSelected,
    this.errorText,
  });

  final String label;
  final List<T> values;
  final T? selected;
  final String Function(T) nameOf;
  final void Function(T value, bool on) onSelected;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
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
                onSelected: (on) => onSelected(value, on),
              ),
          ],
        ),
        if (errorText case final error?)
          Text(error, style: text.bodySmall?.copyWith(color: AppColors.danger)),
      ],
    );
  }
}
