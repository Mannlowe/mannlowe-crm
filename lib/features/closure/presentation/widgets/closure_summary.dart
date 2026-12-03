import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/models/app_data.dart';
import '../../domain/entities/closure_report.dart';

/// Read-only view of a closure report with its parts and evidence.
class ClosureSummary extends StatelessWidget {
  const ClosureSummary({super.key, required this.report, required this.data});
  final ClosureReport report;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final usages = d.usagesOf(report.ticketId);
    final evidence = d.evidenceOf(report.ticketId);
    Widget block(String label, String text) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTypography.label.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(text, style: AppTypography.body),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(report.summary, style: AppTypography.heading)),
                  const SizedBox(width: AppSpacing.sm),
                  StatusBadge.approval(report.status),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              block('Root cause', report.rootCause),
              block('Resolution', report.resolution),
              block('Work performed', report.workPerformed),
              block('Engineer remarks', report.remarks),
              if (report.decisionNote != null) block('Reviewer note', report.decisionNote!),
              InfoRow('Completed', report.completedAt.dateTimeLabel),
              InfoRow('Labour', '${report.labourHours} h'),
              InfoRow('Submitted', '${report.submittedAt.dateTimeLabel} · ${d.userName(report.submittedBy)}'),
              if (report.decidedBy != null) InfoRow('Reviewed by', d.userName(report.decidedBy)),
            ],
          ),
        ),
        const SectionHeader('Spare parts used'),
        if (usages.isEmpty)
          const Text('None recorded.', style: AppTypography.caption)
        else
          AppCard(
            child: Column(
              children: [for (final u in usages) InfoRow('${d.part(u.partId)?.name ?? 'Part'} × ${u.quantity}', u.totalPaise.inr)],
            ),
          ),
        const SectionHeader('Evidence'),
        if (evidence.isEmpty)
          const Text('No photos.', style: AppTypography.caption)
        else
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.82,
            children: [
              for (final e in evidence)
                Column(
                  children: [
                    Expanded(child: MockImage(seed: e.seed)),
                    Text(e.phase.label, style: AppTypography.caption),
                  ],
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
