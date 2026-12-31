import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/providers/session.dart';
import '../../../auth/presentation/widgets/select_field.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../social/presentation/providers/paged_list.dart';
import '../../../social/presentation/providers/social.dart';

/// One switch per own profile.
class PrivacyPage extends ConsumerStatefulWidget {
  const PrivacyPage({super.key});

  @override
  ConsumerState<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends ConsumerState<PrivacyPage> {
  /// Profiles that are being saved, with the new value.
  final _saving = <String, bool>{};

  Future<void> _set(String id, bool isPrivate) async {
    setState(() => _saving[id] = isPrivate);
    await runAction(
      context,
      () => ref.read(sessionProvider.notifier).editProfile(id, {'isPrivate': isPrivate}),
    );
    if (!mounted) return;
    ref
      ..invalidate(profileDetailProvider(id))
      ..invalidate(profileListProvider); // waiting followers may have come in
    setState(() => _saving.remove(id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final profiles = ref.watch(meProvider)?.profiles ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsPrivacy), titleTextStyle: text.titleMedium),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.privateSwitchBody,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ),
          for (final profile in profiles)
            SwitchListTile(
              title: Text(l10n.privateSwitch),
              subtitle: Text(l10n.privacyFor(profile.name)),
              value: _saving[profile.id] ?? profile.isPrivate,
              onChanged: _saving.containsKey(profile.id)
                  ? null
                  : (value) => _set(profile.id, value),
            ),
          const Divider(color: AppColors.field),
          for (final profile in profiles)
            ListTile(
              title: Text(l10n.whoMayMessage(profile.name)),
              subtitle: Text(l10n.policyName(profile.messagePolicy)),
              trailing: const Icon(Iconsax.arrow_down_1_copy, size: 18),
              onTap: () async {
                final chosen = await showOptions(
                  context,
                  title: l10n.whoMayMessage(profile.name),
                  options: const ['EVERYONE', 'FRIENDS', 'NOBODY'],
                  nameOf: l10n.policyName,
                );
                if (chosen == null || chosen == profile.messagePolicy || !context.mounted) {
                  return;
                }
                await runAction(
                  context,
                  () => ref.read(sessionProvider.notifier).editProfile(profile.id, {
                    'messagePolicy': chosen,
                  }),
                );
              },
            ),
        ],
      ),
    );
  }
}
