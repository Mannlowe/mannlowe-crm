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

/// Short work notes by kind (inspection, diagnosis, repair, testing, note).
class ServiceNotesScreen extends ConsumerStatefulWidget {
  const ServiceNotesScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<ServiceNotesScreen> createState() => _ServiceNotesScreenState();
}

class _ServiceNotesScreenState extends ConsumerState<ServiceNotesScreen> {
  final _form = GlobalKey<FormState>();
  final _text = TextEditingController();
  WorkLogKind _kind = WorkLogKind.note;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ref.actions.run(
      context,
      (s, a) => s.addWorkLog(actor: a, ticketId: widget.ticketId, kind: _kind, text: _text.text),
      success: 'Note added',
    );
    if (ok && mounted) {
      _text.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FieldJobGate(
      ticketId: widget.ticketId,
      title: 'Service notes',
      allowed: (t) => t.status.allowsSiteWork,
      closedMessage: 'Notes are added while you are working on site.',
      builder: (context, ticket) {
        final logs = ref.data.workLogsOf(ticket.id).reversed.toList();
        return AppScaffold.list(
          title: 'Service notes',
          subtitle: ticket.number,
          children: [
            JobHeader(ticket: ticket),
            AppCard(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final k in WorkLogKind.values)
                          ChoiceChip(label: Text(k.label), selected: _kind == k, onSelected: (_) => setState(() => _kind = k)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _text,
                      label: 'Note',
                      maxLines: 5,
                      minLines: 3,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      validator: (v) => Validators.required(v, 'Note'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PrimaryButton(label: 'Add note', onPressed: _save),
                  ],
                ),
              ),
            ),
            const SectionHeader('Activity history'),
            if (logs.isEmpty)
              const EmptyStateWidget(icon: Icons.notes_rounded, title: 'No notes yet', compact: true)
            else
              for (final log in logs)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusBadge(log.kind.label, tone: BadgeTone.primary, dense: true),
                            const Spacer(),
                            Text(log.at.dateTimeLabel, style: AppTypography.caption),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(log.text, style: AppTypography.body),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}
