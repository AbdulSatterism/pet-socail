import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/paged.dart';
import '../../services/api_exception.dart';
import 'app_button.dart';
import 'state_views.dart';

/// Scrolls a [PagedItems] list: loads more near the end, loads again after a pull down,
/// and shows the loading, empty and error states under the [header].
class PagedView<T> extends StatelessWidget {
  const PagedView({
    required this.list,
    required this.itemBuilder,
    required this.onRefresh,
    required this.onLoadMore,
    required this.skeleton,
    required this.empty,
    this.header = const [],
    this.footer,
    this.columns,
    this.controller,
    super.key,
  });

  final AsyncValue<PagedItems<T>> list;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Widget skeleton;
  final Widget empty;

  /// Above the items, in the same scroll view.
  final List<Widget> header;
  final Widget? footer;

  /// A grid of square cells in place of rows.
  final int? columns;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final loaded = list.value;
    final Widget body;
    if (loaded == null) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: list.hasError && !list.isLoading
            ? ErrorView(error: list.error!, onRetry: onRefresh)
            : skeleton,
      );
    } else if (loaded.items.isEmpty && !loaded.hasMore) {
      body = SliverFillRemaining(hasScrollBody: false, child: empty);
    } else {
      final delegate = SliverChildBuilderDelegate(
        (context, index) => itemBuilder(context, loaded.items[index]),
        childCount: loaded.items.length,
      );
      body = switch (columns) {
        final columns? => SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          delegate: delegate,
        ),
        null => SliverList(delegate: delegate),
      };
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          final near = scroll.metrics.axis == Axis.vertical && scroll.metrics.extentAfter < 800;
          if (near && loaded != null && loaded.moreError == null) onLoadMore();
          return false;
        },
        child: CustomScrollView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            for (final widget in header) SliverToBoxAdapter(child: widget),
            body,
            if (loaded != null && loaded.hasMore)
              SliverToBoxAdapter(
                // A new key per page: a tall phone may show every row without scrolling.
                key: ValueKey(loaded.nextCursor),
                child: _MoreRow(error: loaded.moreError, onLoad: onLoadMore),
              ),
            if (footer case final footer?) SliverToBoxAdapter(child: footer),
          ],
        ),
      ),
    );
  }
}

/// Last row: a spinner, or the error of the next page.
class _MoreRow extends StatefulWidget {
  const _MoreRow({required this.error, required this.onLoad});

  final Object? error;
  final VoidCallback onLoad;

  @override
  State<_MoreRow> createState() => _MoreRowState();
}

class _MoreRowState extends State<_MoreRow> {
  ScrollPosition? _position;

  /// Asks for more when this row can be seen without any scrolling.
  void _check() {
    if (!mounted || widget.error != null) return;
    if ((_position?.extentAfter ?? 0) < 800) widget.onLoad();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: switch (widget.error) {
        final error? => Column(
          spacing: 8,
          children: [
            Text(apiErrorText(l10n, error), textAlign: TextAlign.center),
            AppButton(
              label: l10n.retry,
              kind: AppButtonKind.secondary,
              onPressed: widget.onLoad,
            ),
          ],
        ),
        null => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

extension QuietRefresh on WidgetRef {
  /// Loads a provider again and waits for it. The page itself shows a failure.
  Future<void> refreshQuietly<T>(Refreshable<Future<T>> provider) async {
    try {
      final next = refresh(provider);
      await next;
    } on Exception {
      // Shown by the page.
    }
  }
}
