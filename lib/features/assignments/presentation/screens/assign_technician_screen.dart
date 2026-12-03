import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/app_data.dart';
import '../../../../shared/providers/providers.dart';
import '../../../authentication/domain/entities/app_user.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../domain/usecases/assign_technician.dart';
import '../../domain/usecases/technician_match.dart';

enum _Show {
  all('All'),
  available('Available'),
  region('Same region'),
  skill('Skill match');

  const _Show(this.label);
  final String label;
}

class _Candidate {
  _Candidate(this.user, this.match, this.declined);
  final AppUser user;
  final TechnicianMatch match;
  final String? declined;
}

/// Pick (or change) the engineer for a ticket, ranked by skill, region,
/// availability and workload.
class AssignTechnicianScreen extends ConsumerStatefulWidget {
  const AssignTechnicianScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<AssignTechnicianScreen> createState() => _AssignTechnicianScreenState();
}

class _AssignTechnicianScreenState extends ConsumerState<AssignTechnicianScreen> {
  String? _selected;
  String _query = '';
  _Show _show = _Show.all;

  List<_Candidate> _candidates(AppData d, Ticket t) {
    final region = d.asset(t.assetId)?.region;
    final history = d.assignmentsOf(t.id);
    final list = [
      for (final u in d.technicianUsers.where((u) => u.active))
        _Candidate(
          u,
          TechnicianMatch.evaluate(
            categoryId: t.categoryId,
            siteRegion: region,
            skills: d.profile(u.id)?.skills ?? const [],
            zone: d.profile(u.id)?.zone ?? '',
            availability: d.availabilityOf(u.id),
            activeJobs: d.activeJobCount(u.id),
            rating: d.ratingOf(u.id) ?? d.profile(u.id)?.rating ?? 0,
          ),
          history.where((a) => a.technicianId == u.id && a.status == AssignmentStatus.rejected).map((a) => a.reason).firstOrNull,
        ),
    ];
    final urgent = t.priority == TicketPriority.critical || t.priority == TicketPriority.high;
    list.sort((a, b) => b.match.score(urgent: urgent).compareTo(a.match.score(urgent: urgent)));
    return list;
  }

  Future<void> _assign(AppUser tech, {required bool reassign, required String number, String? current}) async {
    final ok = await ConfirmationBottomSheet.show(
      context,
      title: reassign ? 'Reassign $number?' : 'Assign $number?',
      message: reassign ? '$current is replaced by ${tech.name}. A booked visit will be cancelled.' : '${tech.name} will be asked to accept the job.',
      confirmLabel: reassign ? 'Reassign' : 'Assign',
      icon: Icons.engineering_outlined,
    );
    if (!ok || !mounted) return;
    final done = await ref.actions.run(
      context,
      (s, actor) => s.assignTechnician(actor: actor, ticketId: widget.ticketId, technicianId: tech.id),
      success: '${tech.name} assigned to $number',
    );
    if (done && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final ticket = d.ticket(widget.ticketId);
    if (!ref.can(Permission.assignTechnician) || ticket == null || !d.ticketsFor(ref.session).any((t) => t.id == ticket.id)) {
      return const AppScaffold(title: 'Assign technician', body: PermissionDeniedState(message: 'You cannot assign technicians to this ticket.'));
    }
    final current = d.currentAssignment(ticket.id);
    final holder = current != null && current.status.isActive ? d.user(current.technicianId) : null;

    if (!AssignTechnician.assignable.contains(ticket.status)) {
      return AppScaffold(
        title: 'Assign technician',
        subtitle: ticket.number,
        body: EmptyStateWidget(
          icon: Icons.lock_outline_rounded,
          title: 'Cannot be reassigned',
          message: 'Work has already started (${ticket.status.label.toLowerCase()}).',
        ),
      );
    }

    final all = _candidates(d, ticket);
    final q = _query.trim().toLowerCase();
    final shown = all.where((c) {
      final ok = switch (_show) {
        _Show.all => true,
        _Show.available => c.match.availability == TechnicianAvailability.available,
        _Show.region => c.match.regionMatch,
        _Show.skill => c.match.skillMatch,
      };
      return ok && (q.isEmpty || '${c.user.name} ${d.profile(c.user.id)?.zone ?? ''}'.toLowerCase().contains(q));
    }).toList();
    final selected = all.where((c) => c.user.id == _selected).firstOrNull;
    final asset = d.asset(ticket.assetId);

    return AppScaffold.list(
      title: holder == null ? 'Assign technician' : 'Reassign technician',
      subtitle: ticket.number,
      bottomBar: PrimaryButton(
        label: selected == null ? 'Select a technician' : '${holder == null ? 'Assign' : 'Reassign to'} ${selected.user.name.split(' ').first}',
        onPressed: selected == null ? null : () => _assign(selected.user, reassign: holder != null, number: ticket.number, current: holder?.name),
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [StatusBadge.priority(ticket.priority, dense: true), StatusBadge.sla(ticket.slaState(d.now), dense: true)],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(ticket.title, style: AppTypography.bodyStrong),
              Text('${d.categoryName(ticket.categoryId)} · ${asset?.site ?? ''} (${asset?.region ?? '—'})', style: AppTypography.caption),
              if (holder != null) Text('Currently: ${holder.name} (${current!.status.label.toLowerCase()})', style: AppTypography.caption),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SearchField(hint: 'Search name or zone', onChanged: (v) => setState(() => _query = v)),
        const SizedBox(height: AppSpacing.sm),
        FilterChipRow<_Show>(options: _Show.values, selected: _show, onSelected: (s) => setState(() => _show = s), labelOf: (s) => s.label),
        const SizedBox(height: AppSpacing.md),
        if (shown.isEmpty)
          const EmptyStateWidget(title: 'No technician matches', compact: true)
        else
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _CandidateTile(
                candidate: shown[i],
                zone: d.profile(shown[i].user.id)?.zone ?? '',
                best: shown[i] == all.first,
                current: shown[i].user.id == holder?.id,
                selected: shown[i].user.id == _selected,
                onTap: shown[i].user.id == holder?.id ? null : () => setState(() => _selected = shown[i].user.id),
              ),
            ),
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({required this.candidate, required this.zone, required this.best, required this.current, required this.selected, required this.onTap});

  final _Candidate candidate;
  final String zone;
  final bool best;
  final bool current;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final m = candidate.match;
    return Semantics(
      button: true,
      selected: selected,
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.primary : AppColors.border,
        color: selected ? AppColors.primarySoft : AppColors.surface,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserAvatar(name: candidate.user.name, seed: candidate.user.photoSeed),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(candidate.user.name, style: AppTypography.bodyStrong, overflow: TextOverflow.ellipsis)),
                      if (best) const StatusBadge('Best match', tone: BadgeTone.success, dense: true),
                      if (current) const StatusBadge('Current', tone: BadgeTone.neutral, dense: true),
                    ],
                  ),
                  Text('$zone · ★ ${m.rating.toStringAsFixed(1)} · ${m.activeJobs} active', style: AppTypography.caption),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusBadge.availability(m.availability, dense: true),
                      if (m.skillMatch) const StatusBadge('Skill match', tone: BadgeTone.primary, dense: true),
                      if (m.regionMatch) const StatusBadge('Same region', tone: BadgeTone.primary, dense: true),
                    ],
                  ),
                  if (candidate.declined != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text('Declined earlier: ${candidate.declined}', style: AppTypography.caption.copyWith(color: AppColors.warning)),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: onTap == null ? AppColors.border : (selected ? AppColors.primary : AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
