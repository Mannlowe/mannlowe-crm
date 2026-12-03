import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../widgets/closure_summary.dart';

/// Closure order (KT 8.15 / 17): resolution, work performed, parts, images,
/// completion date and remarks, submitted for review.
class ClosureOrderScreen extends ConsumerStatefulWidget {
  const ClosureOrderScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<ClosureOrderScreen> createState() => _ClosureOrderScreenState();
}

class _ClosureOrderScreenState extends ConsumerState<ClosureOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _summary = TextEditingController();
  final _rootCause = TextEditingController();
  final _resolution = TextEditingController();
  final _work = TextEditingController();
  final _remarks = TextEditingController();
  final _hours = TextEditingController(text: '2');
  DateTime? _completedAt;
  bool _seeded = false;
  bool _sent = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final d = ref.data;
    final logs = d.workLogsOf(widget.ticketId);
    String latest(WorkLogKind kind) => logs.where((l) => l.kind == kind).map((l) => l.text).lastOrNull ?? '';
    final previous = d.closureOf(widget.ticketId);
    _summary.text = previous?.summary ?? 'Resolved: ${d.ticket(widget.ticketId)?.title ?? ''}';
    _rootCause.text = previous?.rootCause ?? latest(WorkLogKind.diagnosis);
    _resolution.text = previous?.resolution ?? '';
    _work.text = previous?.workPerformed ?? latest(WorkLogKind.repair);
    _remarks.text = previous?.remarks ?? '';
    if (previous != null) _hours.text = '${previous.labourHours}';
    _completedAt = d.now;
  }

  @override
  void dispose() {
    for (final c in [_summary, _rootCause, _resolution, _work, _remarks, _hours]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ref.actions.run(
      context,
      (s, a) => s.submitClosureReport(
        actor: a,
        ticketId: widget.ticketId,
        summary: _summary.text,
        rootCause: _rootCause.text,
        resolution: _resolution.text,
        workPerformed: _work.text,
        remarks: _remarks.text,
        labourHours: int.parse(_hours.text.trim()),
        completedAt: _completedAt,
      ),
    );
    if (ok && mounted) setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    final mine = ticket != null &&
        d.assignmentsOf(ticket.id).any((a) => a.technicianId == s.user.id && (a.status == AssignmentStatus.accepted || a.status == AssignmentStatus.completed));
    if (ticket == null || !mine) {
      return const AppScaffold(title: 'Closure order', body: PermissionDeniedState(message: 'Only the assigned engineer can close a job.'));
    }
    final report = d.closureOf(ticket.id);

    if (_sent) {
      return AppScaffold(
        title: 'Closure sent',
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.mark_email_read_outlined,
          title: 'Sent for review',
          message: 'A manager or supervisor verifies the work, then ${ticket.number} closes and the invoice is raised.',
          actionLabel: 'Back to ticket',
          onAction: () => context.pushReplacement(Routes.ticket(ticket.id)),
        ),
      );
    }

    // Already submitted or closed: read only.
    if (report != null && (ticket.status == TicketStatus.pendingClosure || ticket.status == TicketStatus.closed)) {
      return AppScaffold.list(title: 'Closure order', subtitle: ticket.number, children: [ClosureSummary(report: report, data: d)]);
    }

    final evidence = d.evidenceOf(ticket.id);
    final hasAfter = evidence.any((e) => e.phase == EvidencePhase.after);
    final needAfter = d.workflow.requireClosureImages;
    final usages = d.usagesOf(ticket.id);
    final ready = ticket.status == TicketStatus.repairCompleted && (!needAfter || hasAfter);

    return AppScaffold(
      title: 'Closure order',
      subtitle: '${ticket.number} · ${d.orgName(ticket.orgId)}',
      bottomBar: PrimaryButton(label: 'Submit for review', onPressed: ready ? _submit : null),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (report?.status == ApprovalStatus.rejected) ...[
              AppCard(
                color: AppColors.warningSoft,
                child: Text('Returned by the reviewer: ${report!.decisionNote ?? ''}', style: AppTypography.body),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppCard(
              child: Column(
                children: [
                  _Check(ok: ticket.status == TicketStatus.repairCompleted, label: 'Repair marked completed', actionLabel: 'Update status', onAction: () => context.push(Routes.jobProgress(ticket.id))),
                  _Check(
                    ok: hasAfter || !needAfter,
                    label: needAfter ? 'At least one “after” photo' : '“After” photo (optional)',
                    actionLabel: hasAfter ? null : 'Add photos',
                    onAction: () => context.push(Routes.jobImages(ticket.id)),
                  ),
                  _Check(ok: d.workLogsOf(ticket.id).isNotEmpty, label: 'Findings recorded', advisory: true),
                  _Check(ok: usages.isNotEmpty, label: usages.isEmpty ? 'No spare parts used' : '${usages.length} spare part line(s)', advisory: true),
                ],
              ),
            ),
            const SectionHeader('Spare parts used'),
            if (usages.isEmpty)
              const Text('None recorded on this job.', style: AppTypography.caption)
            else
              AppCard(
                child: Column(
                  children: [for (final u in usages) InfoRow('${d.part(u.partId)?.name ?? 'Part'} × ${u.quantity}', u.totalPaise.inr)],
                ),
              ),
            const SectionHeader('Images'),
            if (evidence.isEmpty)
              const Text('No photos yet.', style: AppTypography.caption)
            else
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [for (final e in evidence) SizedBox(width: 72, child: Semantics(label: e.caption, child: MockImage(seed: e.seed)))],
              ),
            const SectionHeader('Report'),
            AppTextField(controller: _summary, label: 'Summary', validator: (v) => Validators.required(v, 'Summary')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _rootCause, label: 'Root cause', maxLines: 4, minLines: 2, validator: (v) => Validators.required(v, 'Root cause')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _resolution, label: 'Resolution details', maxLines: 4, minLines: 2, validator: (v) => Validators.required(v, 'Resolution')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _work, label: 'Work performed', maxLines: 4, minLines: 2, validator: (v) => Validators.required(v, 'Work performed')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _remarks, label: 'Engineer remarks', maxLines: 3, minLines: 2, validator: (v) => Validators.required(v, 'Remarks')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _hours,
              label: 'Labour hours',
              keyboardType: TextInputType.number,
              validator: (v) => Validators.positiveInt(v, 'Labour hours'),
            ),
            const SizedBox(height: AppSpacing.md),
            DateTimeField(
              label: 'Completion date',
              value: _completedAt,
              firstDate: ticket.createdAt,
              lastDate: d.now,
              onChanged: (v) => setState(() => _completedAt = v),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.ok, required this.label, this.actionLabel, this.onAction, this.advisory = false});
  final bool ok;
  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Nice to have – never blocks submission.
  final bool advisory;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              ok ? Icons.check_circle_rounded : (advisory ? Icons.info_outline_rounded : Icons.radio_button_unchecked_rounded),
              size: 20,
              color: ok ? AppColors.success : (advisory ? AppColors.textSecondary : AppColors.warning),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(label, style: AppTypography.body)),
            if (!ok && actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      );
}
