import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/services/api_exception.dart';
import '../../data/models.dart';
import '../providers/paged_list.dart';
import 'profile_tile.dart';

/// A list of the API that loads more near its end and again after a pull down.
class ProfileListView extends ConsumerWidget {
  const ProfileListView({
    required this.path,
    this.emptyTitle,
    this.emptyBody,
    this.trailing,
    this.onOpen,
    super.key,
  });

  final String path;
  final String? emptyTitle;
  final String? emptyBody;
  final Widget Function(ProfileSummary profile)? trailing;
  final void Function(ProfileSummary profile)? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = profileListProvider(path);
    final list = ref.watch(provider);
    final loaded = list.value;

    if (loaded == null) {
      return list.hasError && !list.isLoading
          ? ErrorView(error: list.error!, onRetry: () => ref.invalidate(provider))
          : const ProfileTilesSkeleton();
    }
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(provider);
        await ref.read(provider.future).then((_) {}, onError: (_) {});
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.extentAfter < 400 && loaded.moreError == null) {
            ref.read(provider.notifier).loadMore();
          }
          return false;
        },
        child: loaded.items.isEmpty
            ? LayoutBuilder(
                // Scrolls, so pulling down works on an empty list too.
                builder: (context, box) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: EmptyView(
                        icon: Iconsax.pet,
                        title: emptyTitle ?? l10n.listEmptyTitle,
                        body: emptyBody ?? l10n.listEmptyBody,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: loaded.items.length + (loaded.hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == loaded.items.length) return _MoreRow(list: loaded, path: path);
                  final profile = loaded.items[index];
                  return ProfileTile(
                    key: ValueKey(profile.id),
                    profile: profile,
                    trailing: trailing?.call(profile),
                    onOpen: onOpen == null ? null : () => onOpen!(profile),
                  );
                },
              ),
      ),
    );
  }
}

/// Last row: a spinner, or the error of the next page. A tall phone may show every
/// loaded row without scrolling, so being built also asks for more.
class _MoreRow extends ConsumerStatefulWidget {
  const _MoreRow({required this.list, required this.path});

  final PagedItems<ProfileSummary> list;
  final String path;

  @override
  ConsumerState<_MoreRow> createState() => _MoreRowState();
}

class _MoreRowState extends ConsumerState<_MoreRow> {
  void _load() => ref.read(profileListProvider(widget.path).notifier).loadMore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.list.moreError == null) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: switch (widget.list.moreError) {
        final error? => Column(
          spacing: 8,
          children: [
            Text(apiErrorText(l10n, error), textAlign: TextAlign.center),
            AppButton(label: l10n.retry, kind: AppButtonKind.secondary, onPressed: _load),
          ],
        ),
        null => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
