import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/presentation/widgets/state_views.dart';
import '../../../core/theme/app_theme.dart';
import '../../../posts/presentation/widgets/post_grid.dart';
import '../../data/models.dart';
import '../providers/social.dart';
import '../widgets/profile_list_view.dart';
import '../widgets/profile_tile.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _text = TextEditingController();
  Timer? _pause;
  String _query = '';

  @override
  void dispose() {
    _pause?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Searches when the user stops typing.
  void _onChanged(String value) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 350), () => _search(value));
    setState(() {}); // shows or hides the clear button
  }

  void _search(String value) {
    _pause?.cancel();
    if (mounted) setState(() => _query = value.trim());
  }

  void _remember(ProfileSummary profile) =>
      ref.read(recentProfilesProvider.notifier).add(profile.id);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Kept while the page is open, so remembering works from the results too.
    ref.watch(recentProfilesProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsets.only(right: AppSizes.sidePadding),
            child: Semantics(
              label: l10n.search,
              child: TextField(
                controller: _text,
                autofocus: true,
                maxLength: 60,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  counterText: '',
                  isDense: true,
                  fillColor: AppColors.field,
                  suffixIcon: _text.text.isEmpty
                      ? const Icon(Iconsax.search_normal_copy, size: 20)
                      : IconButton(
                          tooltip: l10n.searchClear,
                          icon: const Icon(Iconsax.close_circle_copy, size: 20),
                          onPressed: () {
                            _text.clear();
                            _search('');
                          },
                        ),
                ),
              ),
            ),
          ),
          bottom: _query.isEmpty
              ? null
              : TabBar(
                  tabs: [
                    Tab(text: l10n.searchPets),
                    Tab(text: l10n.searchPages),
                    Tab(text: l10n.searchPosts),
                  ],
                ),
        ),
        body: _query.isEmpty
            ? _Start(onOpen: _remember)
            : TabBarView(
                children: [
                  for (final kind in ['PET', 'PAGE'])
                    ProfileListView(
                      path: Uri(
                        path: '/search/profiles',
                        queryParameters: {'q': _query, 'kind': kind},
                      ).toString(),
                      emptyTitle: l10n.searchEmptyTitle,
                      emptyBody: l10n.searchEmptyBody,
                      onOpen: _remember,
                    ),
                  PostGrid(
                    path: Uri(
                      path: '/search/posts',
                      queryParameters: {'q': _query},
                    ).toString(),
                    emptyTitle: l10n.searchEmptyTitle,
                    emptyBody: l10n.searchEmptyBody,
                  ),
                ],
              ),
      ),
    );
  }
}

/// Before a search: what was opened last, and suggestions.
class _Start extends ConsumerWidget {
  const _Start({required this.onOpen});

  final void Function(ProfileSummary) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final recent = ref.watch(recentProfilesProvider).value ?? const [];
    final suggested = ref.watch(suggestedProvider);
    final found = suggested.value;
    if (found == null) {
      return suggested.hasError && !suggested.isLoading
          ? ErrorView(error: suggested.error!, onRetry: () => ref.invalidate(suggestedProvider))
          : const ProfileTilesSkeleton();
    }

    Widget heading(String title, {Widget? action}) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.sidePadding, 16, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
          ?action,
        ],
      ),
    );
    return ListView(
      children: [
        if (recent.isNotEmpty) ...[
          heading(
            l10n.searchRecent,
            action: TextButton(
              onPressed: () => ref.read(recentProfilesProvider.notifier).clear(),
              child: Text(l10n.searchClear),
            ),
          ),
          for (final profile in recent)
            ProfileTile(profile: profile, onOpen: () => onOpen(profile)),
        ],
        if (found.isNotEmpty) ...[
          heading(l10n.searchSuggested),
          for (final profile in found) ProfileTile(profile: profile, onOpen: () => onOpen(profile)),
        ],
      ],
    );
  }
}
