import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/widgets/auth_scaffold.dart';
import '../../../auth/presentation/widgets/form_action.dart';
import '../../../core/presentation/widgets/app_button.dart';
import '../../../core/presentation/widgets/app_sheet.dart';
import '../../../core/presentation/widgets/app_text_field.dart';
import '../../../core/presentation/widgets/run_action.dart';
import '../../data/models.dart';
import '../providers/social.dart';

Future<void> showReportSheet(BuildContext context, Profile profile) async {
  final l10n = AppLocalizations.of(context);
  final sent = await showAppSheet<bool>(
    context,
    title: l10n.reportTitle,
    builder: (_) => _ReportForm(profileId: profile.id),
  );
  if ((sent ?? false) && context.mounted) showNotice(context, l10n.reportDone);
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.profileId});

  final String profileId;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> with FormAction {
  final _details = TextEditingController();
  ReportReason? _reason;
  bool _checked = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _checked = true);
    final reason = _reason;
    if (reason == null) return;
    final report = ref.read(profileDetailProvider(widget.profileId).notifier).report;
    if (await submit(() => report(reason, _details.text.trim())) && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Keeps the provider while the sheet is open.
    ref.watch(profileDetailProvider(widget.profileId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<ReportReason>(
          groupValue: _reason,
          onChanged: (value) => setState(() => _reason = value),
          child: Column(
            children: [
              for (final reason in ReportReason.values)
                RadioListTile(
                  value: reason,
                  title: Text(l10n.reportReason(reason.code)),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AppTextField(
          label: l10n.reportDetails,
          hint: l10n.reportDetailsHint,
          controller: _details,
          maxLines: 3,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 12),
        FormMessage(message ?? (_checked && _reason == null ? l10n.reportNeedsReason : null)),
        AppButton(label: l10n.reportSend, loading: busy, onPressed: _send),
      ],
    );
  }
}
