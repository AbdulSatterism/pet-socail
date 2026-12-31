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

Future<void> showReportSheet(BuildContext context, ReportTarget target, String id) async {
  final l10n = AppLocalizations.of(context);
  final sent = await showAppSheet<bool>(
    context,
    title: l10n.reportTitle,
    builder: (_) => _ReportForm(target: target, id: id),
  );
  if ((sent ?? false) && context.mounted) showNotice(context, l10n.reportDone);
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.target, required this.id});

  final ReportTarget target;
  final String id;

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
    final send = ref.read(sendReportProvider);
    final sent = await submit(
      () => send(widget.target, widget.id, reason, _details.text.trim()),
    );
    if (sent && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
