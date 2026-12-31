import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/services/api_exception.dart';
import '../providers/publisher.dart';

/// Posts and stories that are still on their way, with retry when one is stuck.
class PublishStatus extends ConsumerWidget {
  const PublishStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      for (final publication in ref.watch(publisherProvider))
        _Row(key: ValueKey(publication.id), publication: publication),
    ],
  );
}

class _Row extends ConsumerWidget {
  const _Row({required this.publication, super.key});

  final Publication publication;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final Publication(:id, :state, :uploaded, :pictures, :isStory, :error) = publication;
    final failed = state == PublishState.failed;
    final publisher = ref.read(publisherProvider.notifier);
    final status = switch (state) {
      PublishState.failed => '${l10n.uploadFailed} ${apiErrorText(l10n, error!)}',
      PublishState.waiting => l10n.uploadWaiting,
      PublishState.sending when uploaded.length < pictures.length => l10n.uploadStep(
        uploaded.length + 1,
        pictures.length,
      ),
      PublishState.sending => null,
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: failed ? AppColors.danger : AppColors.field),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(isStory ? l10n.uploadStory : l10n.uploadPost, style: text.titleSmall),
          if (status != null)
            Semantics(liveRegion: true, child: Text(status, style: text.bodySmall)),
          if (failed)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () => publisher.discard(id), child: Text(l10n.discard)),
                TextButton(onPressed: () => publisher.retry(id), child: Text(l10n.retry)),
              ],
            )
          else
            // One step more than the pictures: the post itself.
            LinearProgressIndicator(value: (uploaded.length + 0.3) / (pictures.length + 1)),
        ],
      ),
    );
  }
}
