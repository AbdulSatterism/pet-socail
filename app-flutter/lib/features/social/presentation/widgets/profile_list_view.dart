import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/presentation/widgets/paged_view.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../data/models.dart';
import '../providers/paged_list.dart';
import 'profile_tile.dart';

/// Rows of profiles from any list of the API.
class ProfileListView extends ConsumerWidget {
  const ProfileListView({
    required this.path,
    this.emptyTitle,
    this.emptyBody,
    this.trailing,
    this.onOpen,
    this.header = const [],
    this.controller,
    this.rowBuilder,
    super.key,
  });

  final String path;
  final String? emptyTitle;
  final String? emptyBody;
  final Widget Function(ProfileSummary profile)? trailing;
  final void Function(ProfileSummary profile)? onOpen;
  final List<Widget> header;
  final ScrollController? controller;

  /// In place of the usual row.
  final Widget Function(ProfileSummary profile)? rowBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = profileListProvider(path);
    return PagedView(
      list: ref.watch(provider),
      controller: controller,
      header: header,
      onRefresh: () => ref.refreshQuietly(provider.future),
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      skeleton: const ProfileTilesSkeleton(),
      empty: EmptyView(
        icon: Iconsax.pet,
        title: emptyTitle ?? l10n.listEmptyTitle,
        body: emptyBody ?? l10n.listEmptyBody,
      ),
      itemBuilder: (context, profile) => rowBuilder?.call(profile) ?? ProfileTile(
        key: ValueKey(profile.id),
        profile: profile,
        trailing: trailing?.call(profile),
        onOpen: onOpen == null ? null : () => onOpen!(profile),
      ),
    );
  }
}
