import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/services/dio_client.dart';

part 'push_page.g.dart';

/// Which push messages are on, by category of the API.
@riverpod
class PushSettings extends _$PushSettings {
  @override
  Future<Map<String, bool>> build() async => _read(
    await ref.read(dioClientProvider).get<Json>('/me/push-settings'),
  );

  Map<String, bool> _read(Json json) => json.cast<String, bool>();

  /// Shows the change at once and takes it back when it fails.
  Future<void> set(String category, bool on) async {
    final before = state.requireValue;
    state = AsyncData({...before, category: on});
    try {
      final json = await ref
          .read(dioClientProvider)
          .patch<Json>('/me/push-settings', body: {category: on});
      if (ref.mounted) state = AsyncData(_read(json));
    } on Exception {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }
}

class PushPage extends ConsumerWidget {
  const PushPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final settings = ref.watch(pushSettingsProvider);
    final values = settings.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsPush), titleTextStyle: text.titleMedium),
      body: values == null
          ? settings.hasError && !settings.isLoading
                ? ErrorView(
                    error: settings.error!,
                    onRetry: () => ref.invalidate(pushSettingsProvider),
                  )
                : const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.pushHint,
                    style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                  ),
                ),
                for (final (category, label) in [
                  ('MESSAGES', l10n.pushMessages),
                  ('FRIENDS', l10n.pushFriends),
                  ('REACTIONS', l10n.pushReactions),
                  ('COMMENTS', l10n.pushComments),
                  ('ANNOUNCEMENTS', l10n.pushAnnouncements),
                ])
                  SwitchListTile(
                    title: Text(label),
                    value: values[category] ?? true,
                    onChanged: (on) => runAction(
                      context,
                      () => ref.read(pushSettingsProvider.notifier).set(category, on),
                    ),
                  ),
              ],
            ),
    );
  }
}
