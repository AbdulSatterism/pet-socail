import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/api_exception.dart';
import '../services/dio_client.dart';

/// The loaded part of a list.
class PagedItems<T> {
  const PagedItems(this.items, this.nextCursor, {this.loadingMore = false, this.moreError});

  final List<T> items;
  final String? nextCursor;
  final bool loadingMore;

  /// Loading the next page failed; what is loaded stays on the page.
  final Object? moreError;

  bool get hasMore => nextCursor != null;

  PagedItems<T> withItems(List<T> items) =>
      PagedItems(items, nextCursor, loadingMore: loadingMore, moreError: moreError);
}

/// Loads a list page by page. `build` returns `loadPage()`.
mixin PagedLoader<T> on AnyNotifier<AsyncValue<PagedItems<T>>, PagedItems<T>> {
  Future<PageOf<T>> fetch(String? cursor);
  String idOf(T item);

  Future<PagedItems<T>> loadPage([String? cursor]) async {
    final page = await fetch(cursor);
    return PagedItems(page.items, page.nextCursor);
  }

  Future<void> loadMore() async {
    final before = state.value;
    if (before == null || !before.hasMore || before.loadingMore) return;
    state = AsyncData(PagedItems(before.items, before.nextCursor, loadingMore: true));
    try {
      final more = await loadPage(before.nextCursor);
      if (!ref.mounted) return;
      // Something may have been added or removed meanwhile, or moved to a later page.
      final now = state.value?.items ?? before.items;
      final known = {for (final item in now) idOf(item)};
      state = AsyncData(
        PagedItems([
          ...now,
          ...more.items.where((item) => !known.contains(idOf(item))),
        ], more.nextCursor),
      );
    } on ApiException catch (error) {
      if (!ref.mounted) return;
      final now = state.value?.items ?? before.items;
      state = AsyncData(PagedItems(now, before.nextCursor, moreError: error));
    }
  }

  /// Somebody still shows this list.
  bool get isOpen => ref.mounted;

  void change(List<T> Function(List<T> items) edit) {
    if (state.value case final now?) state = AsyncData(now.withItems(edit(now.items)));
  }

  void remove(String id) => change((items) => [...items.where((item) => idOf(item) != id)]);
}
