import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/services/api_exception.dart';

/// Loading and error state shared by every form page.
mixin FormAction<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;
  String? message;

  /// Runs [action] once at a time. Returns true when it worked.
  Future<bool> submit(Future<void> Function() action) async {
    if (busy) return false;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      message = null;
    });
    String? failure;
    try {
      await action();
    } on Exception catch (error) {
      if (mounted) failure = apiErrorText(AppLocalizations.of(context), error);
    }
    if (mounted) {
      setState(() {
        busy = false;
        message = failure;
      });
    }
    return failure == null && mounted;
  }
}

bool isEmail(String value) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(value);
