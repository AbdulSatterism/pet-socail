import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config/env.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../auth/presentation/widgets/log_out_button.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/app_avatar.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/connection_check_card.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = switch (ref.watch(sessionProvider).value) {
      SignedIn(:final me) => me,
      _ => null,
    };
    return TabScaffold(
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.sidePadding),
        children: [
          if (me?.activePet case final pet?) _PetHeader(me: me!, pet: pet),
          const SizedBox(height: 24),
          AppButton(
            label: l10n.logOut,
            kind: AppButtonKind.secondary,
            onPressed: () => confirmLogOut(context, ref),
          ),
          const SizedBox(height: 24),
          if (kDebugMode) const ConnectionCheckCard(),
        ],
      ),
    );
  }
}

class _PetHeader extends StatelessWidget {
  const _PetHeader({required this.me, required this.pet});

  final Me me;
  final PetProfile pet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final place = [me.area?.name, me.city?.name].nonNulls.join(', ');
    final facts = [
      if (pet.species case final species?) l10n.speciesName(species),
      ?pet.breed,
      if (pet.gender case final gender? when gender != PetGender.unknown.code)
        l10n.genderName(gender),
    ];
    return Column(
      spacing: 4,
      children: [
        AppAvatar(
          name: pet.name,
          size: 112,
          imageUrl: switch (pet.avatarUrl) {
            final url? => Env.resolve(url),
            null => null,
          },
        ),
        const SizedBox(height: 8),
        Text(pet.name, style: text.titleLarge, textAlign: TextAlign.center),
        Text('@${pet.handle}', style: text.bodySmall),
        if (me.fullName case final name?) Text(l10n.petOwner(name), textAlign: TextAlign.center),
        if (place.isNotEmpty) Text(place, style: text.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final fact in facts)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: const ShapeDecoration(
                  color: AppColors.primary100,
                  shape: StadiumBorder(),
                ),
                child: Text(fact, style: text.labelSmall),
              ),
          ],
        ),
        if (pet.bio case final bio?) ...[
          const SizedBox(height: 8),
          Text(bio, textAlign: TextAlign.center),
        ],
      ],
    );
  }
}
