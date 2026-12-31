import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';

/// "5m", "2h", "3d", and a date after a week.
String timeAgo(BuildContext context, DateTime time) {
  final l10n = AppLocalizations.of(context);
  final age = DateTime.now().difference(time);
  if (age.inMinutes < 1) return l10n.timeNow;
  if (age.inHours < 1) return l10n.timeMinutes(age.inMinutes);
  if (age.inDays < 1) return l10n.timeHours(age.inHours);
  if (age.inDays < 7) return l10n.timeDays(age.inDays);
  return MaterialLocalizations.of(context).formatShortDate(time.toLocal());
}
