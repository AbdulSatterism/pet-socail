import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/data/models.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/services/dio_client.dart';
import '../../../social/presentation/widgets/profile_tile.dart';

part 'sessions_page.g.dart';

typedef PhoneSession = ({String id, DateTime lastUsed, bool isThis});

@riverpod
Future<List<PhoneSession>> phoneSessions(Ref ref) async {
  final data = await ref.watch(dioClientProvider).get<List<dynamic>>('/me/sessions');
  return [
    for (final item in data.cast<Json>())
      (
        id: item['id'] as String,
        lastUsed: DateTime.parse(item['lastUsedAt'] as String).toLocal(),
        isThis: item['current'] as bool,
      ),
  ];
}

/// Where this account is logged in.
class SessionsPage extends ConsumerWidget {
  const SessionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final format = MaterialLocalizations.of(context);
    final sessions = ref.watch(phoneSessionsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsSessions),
        titleTextStyle: Theme.of(context).textTheme.titleMedium,
      ),
      body: switch (sessions) {
        AsyncValue(value: final phones?) => ListView(
          children: [
            for (final phone in phones)
              ListTile(
                leading: const Icon(Iconsax.mobile_copy),
                title: Text(phone.isThis ? l10n.sessionThis : l10n.sessionOther),
                subtitle: Text(l10n.sessionLast(format.formatMediumDate(phone.lastUsed))),
                trailing: phone.isThis
                    ? null
                    : TextButton(
                        onPressed: () async {
                          final client = ref.read(dioClientProvider);
                          final done = await runAction(
                            context,
                            () => client.delete<void>('/me/sessions/${phone.id}'),
                          );
                          if (done && context.mounted) ref.invalidate(phoneSessionsProvider);
                        },
                        child: Text(l10n.logOut),
                      ),
              ),
          ],
        ),
        AsyncValue(:final error?, isLoading: false) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(phoneSessionsProvider),
        ),
        _ => const ProfileTilesSkeleton(),
      },
    );
  }
}
