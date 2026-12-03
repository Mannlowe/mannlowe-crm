import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../../service_activity/presentation/widgets/field_job.dart';

/// Spare parts consumed on this job (KT 8.11): selected parts summary and history.
class JobPartsScreen extends ConsumerWidget {
  const JobPartsScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FieldJobGate(
      ticketId: ticketId,
      title: 'Spare parts',
      allowed: (t) => t.status != TicketStatus.assigned,
      closedMessage: 'Accept the job first.',
      builder: (context, ticket) {
        final d = ref.data;
        final usages = d.usagesOf(ticket.id);
        final total = usages.fold<int>(0, (sum, u) => sum + u.totalPaise);
        final canAdd = ticket.status.allowsSiteWork && ref.can(Permission.manageParts);
        return AppScaffold.list(
          title: 'Spare parts',
          subtitle: ticket.number,
          bottomBar: canAdd
              ? PrimaryButton(label: 'Add spare part', icon: Icons.add_rounded, onPressed: () => context.push(Routes.jobAddPart(ticket.id)))
              : null,
          children: [
            JobHeader(ticket: ticket),
            if (!canAdd && !ticket.status.isTerminal)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.md),
                child: Text('Parts can be added once you are on site.', style: AppTypography.caption),
              ),
            const SectionHeader('Used on this job'),
            if (usages.isEmpty)
              const EmptyStateWidget(icon: Icons.inventory_2_outlined, title: 'No parts used yet', compact: true)
            else ...[
              for (final u in usages)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(d.part(u.partId)?.name ?? 'Part', style: AppTypography.bodyStrong),
                        Text('Part no. ${d.part(u.partId)?.sku ?? '—'}', style: AppTypography.caption),
                        const SizedBox(height: AppSpacing.sm),
                        InfoRow('Quantity', '${u.quantity} ${u.unit}', dense: true),
                        InfoRow('Value', u.totalPaise.inr, dense: true),
                        if (u.remarks.isNotEmpty) InfoRow('Remarks', u.remarks, dense: true),
                        Text(u.at.dateTimeLabel, style: AppTypography.caption),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => context.push('${Routes.jobRma(ticket.id)}?part=${u.partId}'),
                            icon: const Icon(Icons.assignment_return_outlined, size: 18),
                            label: const Text('Raise RMA'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              AppCard(child: InfoRow('Total parts value', total.inr, bold: true)),
            ],
          ],
        );
      },
    );
  }
}
