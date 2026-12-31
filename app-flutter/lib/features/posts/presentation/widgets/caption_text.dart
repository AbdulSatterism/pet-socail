import 'package:flutter/gestures.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/data/constants/color_constants.dart';
import '../../../core/router/routes.dart';

/// Text with hashtags and @handles that open their page. Long text starts with two lines and "more".
class CaptionText extends StatefulWidget {
  const CaptionText(this.text, {this.expanded = false, super.key});

  final String text;

  /// Shows everything from the start.
  final bool expanded;

  @override
  State<CaptionText> createState() => _CaptionTextState();
}

class _CaptionTextState extends State<CaptionText> {
  // The same characters as on the server.
  static final _link = RegExp(
    r'#([\p{L}\p{M}\p{N}_]{1,50})|(?<![\w@])@([a-z0-9_]{2,40})',
    unicode: true,
    caseSensitive: false,
  );
  static const _lines = 2;

  late bool _open = widget.expanded;
  final _taps = <TapGestureRecognizer>[];
  List<InlineSpan> _spans = const [];

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(CaptionText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _build();
  }

  void _build() {
    _clear();
    final spans = <InlineSpan>[];
    var end = 0;
    for (final match in _link.allMatches(widget.text)) {
      if (match.start > end) spans.add(TextSpan(text: widget.text.substring(end, match.start)));
      // The API finds a profile by its handle too.
      final route = match[1] != null
          ? Routes.tag(match[1]!.toLowerCase())
          : Routes.profileOf(match[2]!.toLowerCase());
      final tap = TapGestureRecognizer()..onTap = () => context.push(route);
      _taps.add(tap);
      spans.add(
        TextSpan(
          text: match[0],
          recognizer: tap,
          style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.heading),
        ),
      );
      end = match.end;
    }
    if (end < widget.text.length) spans.add(TextSpan(text: widget.text.substring(end)));
    _spans = spans;
  }

  void _clear() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final span = TextSpan(children: _spans, style: Theme.of(context).textTheme.bodyMedium);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: span,
          maxLines: _lines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final isLong = painter.didExceedMaxLines && !widget.expanded;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              span,
              maxLines: _open || !isLong ? null : _lines,
              overflow: _open || !isLong ? null : TextOverflow.ellipsis,
            ),
            if (isLong)
              InkWell(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    _open ? l10n.less : l10n.more,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
