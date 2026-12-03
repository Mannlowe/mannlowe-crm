import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/evidence.dart';
import '../widgets/field_job.dart';

/// Before / during / after repair photos (KT 8.9), camera or gallery.
class ServiceImagesScreen extends ConsumerStatefulWidget {
  const ServiceImagesScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<ServiceImagesScreen> createState() => _ServiceImagesScreenState();
}

class _ServiceImagesScreenState extends ConsumerState<ServiceImagesScreen> {
  Future<void> _add(EvidencePhase phase) async {
    final drafts = await AttachmentPickerSheet.show(context, title: '${phase.label} repair photo');
    if (drafts == null || drafts.isEmpty || !mounted) return;
    final caption = await FormSheet.show<String>(
      context,
      title: 'Describe the photo',
      builder: (_) => const _CaptionForm(),
    );
    if (caption == null || !mounted) return;
    await ref.actions.run(
      context,
      (s, a) => s.addEvidence(actor: a, ticketId: widget.ticketId, phase: phase, caption: caption),
      success: '${phase.label} photo added',
    );
  }

  void _preview(Evidence e) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MockImage(seed: e.seed, aspectRatio: 4 / 3),
              const SizedBox(height: AppSpacing.md),
              Text(e.caption, style: AppTypography.bodyStrong),
              Text('${e.phase.label} · ${e.at.dateTimeLabel}', style: AppTypography.caption),
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FieldJobGate(
      ticketId: widget.ticketId,
      title: 'Service photos',
      allowed: (t) => t.status.allowsEvidence,
      closedMessage: 'Photos are taken once you have reached the site.',
      builder: (context, ticket) {
        final d = ref.data;
        final evidence = d.evidenceOf(ticket.id);
        final needsAfter = d.workflow.requireClosureImages && !evidence.any((e) => e.phase == EvidencePhase.after);
        return AppScaffold.list(
          title: 'Service photos',
          subtitle: ticket.number,
          children: [
            JobHeader(ticket: ticket),
            if (needsAfter)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: Text('An “after” photo is required before the closure can be submitted.', style: AppTypography.caption),
              ),
            for (final phase in EvidencePhase.values) ...[
              SectionHeader('${phase.label} repair (${evidence.where((e) => e.phase == phase).length})'),
              AttachmentGrid(
                addLabel: 'Add ${phase.label.toLowerCase()}',
                items: [
                  for (final e in evidence.where((e) => e.phase == phase)) AttachmentView(id: e.id, name: e.caption, seed: e.seed),
                ],
                onAdd: () => _add(phase),
                onTap: (view) => _preview(evidence.firstWhere((e) => e.id == view.id)),
              ),
            ],
            const SizedBox(height: AppSpacing.xxl),
          ],
        );
      },
    );
  }
}

class _CaptionForm extends StatefulWidget {
  const _CaptionForm();

  @override
  State<_CaptionForm> createState() => _CaptionFormState();
}

class _CaptionFormState extends State<_CaptionForm> {
  final _caption = TextEditingController();

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(controller: _caption, label: 'Caption (optional)', autofocus: true, textCapitalization: TextCapitalization.sentences),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(label: 'Attach to job', onPressed: () => Navigator.of(context).pop(_caption.text)),
        ],
      );
}
