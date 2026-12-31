import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../social/presentation/widgets/profile_fields.dart';
import '../../data/auth_api.dart';
import '../providers/session.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_action.dart';
import '../widgets/setup_scaffold.dart';

/// Last step of sign-up: the first pet.
class PetSetupPage extends ConsumerStatefulWidget {
  const PetSetupPage({super.key});

  @override
  ConsumerState<PetSetupPage> createState() => _PetSetupPageState();
}

class _PetSetupPageState extends ConsumerState<PetSetupPage> with FormAction {
  late final _form = ProfileFormController(ref.read(authApiProvider), isPage: false);

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final pet = _form.read();
    if (pet == null) return;
    // The router opens Home when the pet is saved.
    await submit(() => ref.read(sessionProvider.notifier).addPet(pet));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SetupScaffold(
      title: l10n.petSetupTitle,
      step: 2,
      button: ListenableBuilder(
        listenable: _form.photo,
        builder: (_, _) => AppButton(
          label: l10n.petFinish,
          loading: busy,
          onPressed: _form.photo.uploading ? null : _save,
        ),
      ),
      children: [ProfileFields(form: _form), FormMessage(message)],
    );
  }
}
