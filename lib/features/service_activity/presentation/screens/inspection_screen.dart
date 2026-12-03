import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/field_job.dart';

/// Inspection & diagnosis (KT 8.10 service notes): fault description, root
/// cause, action taken, resolution summary and recommendations.
class InspectionScreen extends ConsumerStatefulWidget {
  const InspectionScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<InspectionScreen> createState() => _InspectionScreenState();
}

class _InspectionScreenState extends ConsumerState<InspectionScreen> {
  static const _fields = ['Fault description', 'Root cause', 'Action taken', 'Resolution summary', 'Recommendations'];

  final _form = GlobalKey<FormState>();
  late final _controllers = [for (var i = 0; i < _fields.length; i++) TextEditingController()];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final text = [
      for (var i = 0; i < _fields.length; i++)
        if (_controllers[i].text.trim().isNotEmpty) '${_fields[i]}: ${_controllers[i].text.trim()}',
    ].join('\n');
    final ok = await ref.actions.run(
      context,
      (s, a) => s.addWorkLog(actor: a, ticketId: widget.ticketId, kind: WorkLogKind.diagnosis, text: text),
      success: 'Inspection saved',
    );
    if (ok && mounted) {
      for (final c in _controllers) {
        c.clear();
      }
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FieldJobGate(
      ticketId: widget.ticketId,
      title: 'Inspection & diagnosis',
      allowed: (t) => t.status.allowsSiteWork,
      closedMessage: 'Findings are recorded once you have reached the site.',
      builder: (context, ticket) {
        final d = ref.data;
        final history = d.workLogsOf(ticket.id).where((l) => l.kind == WorkLogKind.inspection || l.kind == WorkLogKind.diagnosis).toList().reversed;
        final visit = d.visitsOf(ticket.id).where((v) => v.arrivedAt != null).lastOrNull;
        return AppScaffold(
          title: 'Inspection & diagnosis',
          subtitle: ticket.number,
          bottomBar: PrimaryButton(label: 'Save findings', onPressed: _save),
          body: Form(
            key: _form,
            child: ListView(
              padding: pagePadding(context),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                JobHeader(ticket: ticket),
                if (visit?.arrivedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      'On site since ${visit!.arrivedAt!.dateTimeLabel} (${_span(d.now.difference(visit.arrivedAt!))})',
                      style: AppTypography.caption,
                    ),
                  ),
                for (var i = 0; i < _fields.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: AppTextField(
                      controller: _controllers[i],
                      label: i < 2 ? _fields[i] : '${_fields[i]} (optional)',
                      maxLines: 4,
                      minLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      validator: i < 2 ? (v) => Validators.required(v, _fields[i]) : null,
                    ),
                  ),
                if (history.isNotEmpty) ...[
                  const SectionHeader('Recorded so far'),
                  for (final log in history)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${log.kind.label} · ${log.at.dateTimeLabel}', style: AppTypography.label),
                            const SizedBox(height: AppSpacing.xs),
                            Text(log.text, style: AppTypography.body),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  static String _span(Duration d) => d.inHours > 0 ? '${d.inHours} h ${d.inMinutes % 60} min' : '${d.inMinutes} min';
}
