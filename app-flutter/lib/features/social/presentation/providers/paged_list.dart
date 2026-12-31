import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/providers/session.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/dio_client.dart';
import '../../data/models.dart';

part 'paged_list.g.dart';

/// The loaded part of a list.
class PagedItems<T> {
  const PagedItems(this.items, this.nextCursor, {this.loadingMore = false, this.moreError});

  final List<T> items;
  final String? nextCursor;
  final bool loadingMore;

  /// Loading the next page failed; what is loaded stays on the page.
  final Object? moreError;

  bool get hasMore => nextCursor != null;
}

/// Profiles from any list of the API, such as `/profiles/x/followers`.
@riverpod
class ProfileList extends _$ProfileList {
  @override
  Future<PagedItems<ProfileSummary>> build(String path) async {
    ref.watch(activeProfileIdProvider);
    return _load();
  }

  Future<PagedItems<ProfileSummary>> _load([String? cursor]) async {
    final page = await ref.read(dioClientProvider).getPage(path, cursor: cursor);
    return PagedItems([...page.items.map(ProfileSummary.fromJson)], page.nextCursor);
  }

  Future<void> loadMore() async {
    final now = state.value;
    if (now == null || !now.hasMore || now.loadingMore) return;
    state = AsyncData(PagedItems(now.items, now.nextCursor, loadingMore: true));
    try {
      final more = await _load(now.nextCursor);
      if (!ref.mounted) return;
      // A row can move to a later page while the user scrolls.
      final known = {for (final item in now.items) item.id};
      state = AsyncData(
        PagedItems([
          ...now.items,
          ...more.items.where((item) => !known.contains(item.id)),
        ], more.nextCursor),
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(PagedItems(now.items, now.nextCursor, moreError: error));
    }
  }

  void remove(String id) {
    final now = state.value;
    if (now == null) return;
    state = AsyncData(
      PagedItems([...now.items.where((item) => item.id != id)], now.nextCursor),
    );
  }
}
