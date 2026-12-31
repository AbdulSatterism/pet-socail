import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/auth_api.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../auth/presentation/widgets/auth_scaffold.dart';
import '../../../auth/presentation/widgets/form_action.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/form_page.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../providers/social.dart';
import '../widgets/profile_fields.dart';

/// Adds a pet or a page, or edits an own one.
class ProfileFormPage extends ConsumerStatefulWidget {
  const ProfileFormPage.create({required this.isPage, super.key}) : profile = null;

  ProfileFormPage.edit(OwnProfile this.profile, {super.key}) : isPage = profile.isPage;

  final bool isPage;
  final OwnProfile? profile;

  @override
  ConsumerState<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends ConsumerState<ProfileFormPage> with FormAction {
  late final _form = ProfileFormController(
    ref.read(authApiProvider),
    isPage: widget.isPage,
    profile: widget.profile,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final values = _form.read();
    if (values == null) return;
    final session = ref.read(sessionProvider.notifier);
    final profile = widget.profile;
    final saved = await submit(
      () => profile == null
          ? session.addProfile(values, isPage: widget.isPage)
          : session.editProfile(profile.id, values),
    );
    if (!saved || !mounted) return;
    final l10n = AppLocalizations.of(context);
    showNotice(
      context,
      profile == null ? l10n.actingAs(values['name'] as String) : l10n.saved,
    );
    if (profile != null) ref.invalidate(profileDetailProvider(profile.id));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNew = widget.profile == null;
    return FormPage(
      title: !isNew
          ? l10n.editProfile
          : widget.isPage
          ? l10n.createPage
          : l10n.addPet,
      button: ListenableBuilder(
        listenable: _form.photo,
        builder: (_, _) => AppButton(
          label: isNew ? l10n.create : l10n.save,
          loading: busy,
          onPressed: _form.photo.uploading ? null : _save,
        ),
      ),
      children: [ProfileFields(form: _form), FormMessage(message)],
    );
  }
}
