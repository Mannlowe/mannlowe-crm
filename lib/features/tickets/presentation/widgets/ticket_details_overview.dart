import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/ticket.dart';

/// What the ticket is, where it stands, and who / what is involved.
class TicketOverviewTab extends ConsumerWidget {
  const TicketOverviewTab({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final t = ticket;
    final asset = d.asset(t.assetId);
    final org = d.org(t.orgId);
    final visit = d.liveVisit(t.id);
    final technician = d.assignedTechnician(t.id);
    final assignment = d.currentAssignment(t.id);
    final declined = d.assignmentsOf(t.id).where((a) => a.status == AssignmentStatus.rejected).toList();
    final supportingFiles = d.attachmentsFor(AttachmentOwner.ticket, t.id);
    final isTechnician = s.activeRole == UserRole.technician;
    final sla = t.slaState(d.now);

    return ListView(
      padding: pagePadding(context),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: StatusBadge.ticket(t.status, key: ValueKey(t.status)),
                  ),
                  StatusBadge.priority(t.priority),
                  if (t.status != TicketStatus.cancelled) StatusBadge.sla(sla),
                  if (t.escalated && t.status.isActive) const StatusBadge('Escalated', tone: BadgeTone.danger, icon: Icons.priority_high_rounded),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(t.title, style: AppTypography.title),
              const SizedBox(height: AppSpacing.sm),
              Text(t.description, style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              if (t.escalated && t.escalationReason != null) ...[
                const SizedBox(height: AppSpacing.md),
                _Notice(icon: Icons.priority_high_rounded, color: AppColors.error, text: 'Escalated: ${t.escalationReason}'),
              ],
              const SizedBox(height: AppSpacing.md),
              InfoRow('Service type', d.categoryName(t.categoryId)),
              InfoRow('Created', t.createdAt.dateTimeLabel),
              InfoRow('Last updated', t.updatedAt.relativeTo(d.now)),
              if (t.status != TicketStatus.cancelled) InfoRow('SLA', slaText(t, d.now), valueColor: slaColor(sla)),
              if (t.status.isActive) InfoRow('Resolve by', t.slaDueAt.dateTimeLabel),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TicketProgressCard(status: t.status),
        if (isTechnician) _FieldWorkGrid(ticket: t),
        const SectionHeader('Technician'),
        if (technician == null)
          AppCard(
            child: Row(
              children: [
                const IconWell(Icons.person_search_outlined, color: AppColors.warning, background: AppColors.warningSoft),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    t.status.isTerminal ? 'No technician was assigned.' : 'Waiting to be assigned to a technician.',
                    style: AppTypography.body,
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            onTap: (s.activeRole == UserRole.client || isTechnician) ? null : () => context.push(Routes.technician(technician.id)),
            child: Row(
              children: [
                UserAvatar(name: technician.name, seed: technician.photoSeed, size: 48),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(technician.name, style: AppTypography.bodyStrong),
                      Text(technician.phone, style: AppTypography.caption),
                      if (assignment != null) ...[
                        Text(
                          'Assigned ${assignment.assignedAt.dateTimeLabel} by ${d.userName(assignment.assignedBy)}',
                          style: AppTypography.caption,
                        ),
                        Text(
                          assignment.status == AssignmentStatus.pending
                              ? 'Awaiting response'
                              : 'Accepted ${(assignment.respondedAt ?? assignment.assignedAt).dateTimeLabel}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                StatusBadge.availability(d.availabilityOf(technician.id), dense: true),
              ],
            ),
          ),
        if (declined.isNotEmpty && s.activeRole != UserRole.client) ...[
          const SizedBox(height: AppSpacing.sm),
          for (final a in declined)
            _Notice(icon: Icons.block_rounded, color: AppColors.warning, text: '${d.userName(a.technicianId)} declined: ${a.reason ?? 'no reason given'}'),
        ],
        if (visit != null) ...[
          const SectionHeader('Site visit'),
          AppCard(
            child: Row(
              children: [
                const IconWell(Icons.event_outlined),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(visit.start.dateTimeLabel, style: AppTypography.bodyStrong),
                      Text('Until ${visit.end.timeLabel}${visit.note == null ? '' : ' · ${visit.note}'}', style: AppTypography.caption),
                    ],
                  ),
                ),
                StatusBadge.visit(visit.status, dense: true),
              ],
            ),
          ),
        ],
        const SectionHeader('Equipment'),
        AppCard(
          onTap: asset == null ? null : () => context.push(Routes.asset(asset.id)),
          child: asset == null
              ? const Text('Equipment details are not available.', style: AppTypography.body)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(asset.name, style: AppTypography.bodyStrong)),
                        StatusBadge(
                          asset.underWarranty(d.now) ? 'In warranty' : 'Out of warranty',
                          tone: asset.underWarranty(d.now) ? BadgeTone.success : BadgeTone.warning,
                          dense: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    InfoRow('Model', asset.model, dense: true),
                    InfoRow('Serial', asset.serialNumber, dense: true),
                    InfoRow('Installed', asset.installedOn.dateLabel, dense: true),
                    InfoRow('Warranty until', asset.warrantyUntil.dateLabel, dense: true),
                  ],
                ),
        ),
        const SectionHeader('Customer & site'),
        AppCard(
          onTap: (s.activeRole == UserRole.client || isTechnician || org == null) ? null : () => context.push(Routes.client(org.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(org?.name ?? '—', style: AppTypography.bodyStrong),
              const SizedBox(height: AppSpacing.sm),
              InfoRow('Contact', t.contactName ?? org?.contactName ?? '—', dense: true),
              InfoRow('Mobile', t.contactPhone ?? org?.contactPhone ?? '—', dense: true),
              InfoRow('Email', t.contactEmail ?? org?.contactEmail ?? '—', dense: true),
              InfoRow('Site address', t.siteAddress ?? asset?.address ?? org?.address ?? '—', dense: true),
              if (asset != null) InfoRow('Region', asset.region, dense: true),
            ],
          ),
        ),
        if (supportingFiles.isNotEmpty) ...[
          const SectionHeader('Files from the request'),
          AttachmentGrid(
            items: [for (final a in supportingFiles) AttachmentView.fromAttachment(a)],
            onTap: (a) => context.push(Routes.image(a.id!)),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

/// Position in the lifecycle as a segmented bar, with the next expected step.
class TicketProgressCard extends StatelessWidget {
  const TicketProgressCard({super.key, required this.status});
  final TicketStatus status;

  static const _stages = [
    (TicketStatus.open, 'Request received'),
    (TicketStatus.assigned, 'Technician assigned'),
    (TicketStatus.accepted, 'Job accepted'),
    (TicketStatus.scheduled, 'Visit scheduled'),
    (TicketStatus.enRoute, 'Technician travelling'),
    (TicketStatus.onSite, 'Reached site'),
    (TicketStatus.inspection, 'Inspection'),
    (TicketStatus.inProgress, 'Repair in progress'),
    (TicketStatus.testing, 'Testing'),
    (TicketStatus.repairCompleted, 'Repair completed'),
    (TicketStatus.pendingClosure, 'Closure under review'),
    (TicketStatus.closed, 'Closed'),
  ];

  @override
  Widget build(BuildContext context) {
    if (status == TicketStatus.cancelled) {
      return const AppCard(
        color: AppColors.neutralSoft,
        child: Row(
          children: [
            Icon(Icons.cancel_outlined, color: AppColors.textSecondary),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Text('This request was cancelled. No further work will happen.', style: AppTypography.body)),
          ],
        ),
      );
    }
    final waiting = status == TicketStatus.waitingParts;
    final effective = waiting ? TicketStatus.inProgress : status;
    final index = _stages.indexWhere((s) => s.$1 == effective);
    final next = index + 1 < _stages.length ? _stages[index + 1].$2 : null;
    final color = waiting ? AppColors.warning : (status == TicketStatus.closed ? AppColors.success : AppColors.primary);
    return AppCard(
      semanticLabel: 'Progress: step ${index + 1} of ${_stages.length}, ${_stages[index].$2}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(waiting ? 'Waiting for spare parts' : _stages[index].$2, style: AppTypography.bodyStrong)),
              Text('Step ${index + 1} of ${_stages.length}', style: AppTypography.caption),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (var i = 0; i < _stages.length; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 240),
                    height: 6,
                    margin: EdgeInsets.only(right: i == _stages.length - 1 ? 0 : 3),
                    decoration: BoxDecoration(
                      color: i <= index ? color : AppColors.neutralSoft,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          if (next != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Next: $next', style: AppTypography.caption),
          ],
        ],
      ),
    );
  }
}

/// Technician shortcuts to the on-site forms, enabled by the ticket's state.
class _FieldWorkGrid extends ConsumerWidget {
  const _FieldWorkGrid({required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.data;
    final s = ref.session;
    final mine = d.assignmentsOf(ticket.id).any((a) => a.technicianId == s.user.id && a.status == AssignmentStatus.accepted);
    if (!mine || ticket.status.isTerminal) return const SizedBox.shrink();
    final site = ticket.status.allowsSiteWork;
    final evidence = ticket.status.allowsEvidence;
    final items = <(String, IconData, String, bool)>[
      ('Inspection', Icons.search_rounded, Routes.jobInspection(ticket.id), site && ref.can(Permission.logService)),
      ('Notes', Icons.edit_note_rounded, Routes.jobNotes(ticket.id), site && ref.can(Permission.logService)),
      ('Photos', Icons.photo_camera_outlined, Routes.jobImages(ticket.id), evidence && ref.can(Permission.logService)),
      ('Parts', Icons.inventory_2_outlined, Routes.jobParts(ticket.id), ref.can(Permission.manageParts)),
      ('Expenses', Icons.receipt_outlined, Routes.jobExpenses(ticket.id), ref.can(Permission.submitExpense)),
      ('RMA', Icons.assignment_return_outlined, Routes.jobRma(ticket.id), ref.can(Permission.requestRma)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Field work'),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          childAspectRatio: 1.15,
          children: [
            for (final (label, icon, route, enabled) in items)
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.sm),
                onTap: enabled ? () => context.push(route) : null,
                color: enabled ? AppColors.surface : AppColors.neutralSoft,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: enabled ? AppColors.primary : AppColors.textSecondary),
                    const SizedBox(height: 6),
                    Text(label, style: AppTypography.label.copyWith(color: enabled ? AppColors.textMain : AppColors.textSecondary)),
                  ],
                ),
              ),
          ],
        ),
        if (!site)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text('Inspection, notes and photos open once you confirm you are on site.', style: AppTypography.caption),
          ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(text, style: AppTypography.caption.copyWith(color: AppColors.textMain, fontSize: 13))),
          ],
        ),
      );
}
