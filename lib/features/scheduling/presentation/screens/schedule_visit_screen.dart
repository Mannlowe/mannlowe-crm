import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/permissions/permission.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/providers/providers.dart';
import '../../domain/entities/visit.dart';

/// Book (or move) the site visit: date, time, expected duration and remarks
/// (KT 8.7 / 9.8). Only after the job is accepted.
class ScheduleVisitScreen extends ConsumerStatefulWidget {
  const ScheduleVisitScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  ConsumerState<ScheduleVisitScreen> createState() => _ScheduleVisitScreenState();
}

class _ScheduleVisitScreenState extends ConsumerState<ScheduleVisitScreen> {
  static const _durations = [1, 2, 3, 4, 6, 8];

  final _remarks = TextEditingController();
  DateTime? _start;
  int _hours = 2;
  String? _error;
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final live = ref.data.liveVisit(widget.ticketId);
    if (live != null && live.status == VisitStatus.scheduled) {
      _start = live.start;
      final h = live.end.difference(live.start).inHours;
      _hours = _durations.contains(h) ? h : 2;
      _remarks.text = live.note ?? '';
    }
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  List<Visit> _clashes(DateTime start) {
    final end = start.add(Duration(hours: _hours));
    return ref.data
        .visitsFor(ref.session)
        .where((v) =>
            v.ticketId != widget.ticketId &&
            (v.status == VisitStatus.scheduled || v.status == VisitStatus.enRoute || v.status == VisitStatus.arrived) &&
            start.isBefore(v.end) &&
            end.isAfter(v.start))
        .toList();
  }

  Future<void> _save() async {
    final start = _start;
    if (start == null) {
      setState(() => _error = 'Pick the visit date and time');
      return;
    }
    if (start.isBefore(ref.data.now)) {
      setState(() => _error = 'The visit cannot be in the past');
      return;
    }
    final ok = await ref.actions.run(
      context,
      (s, a) => s.scheduleVisit(
        actor: a,
        ticketId: widget.ticketId,
        start: start,
        end: start.add(Duration(hours: _hours)),
        note: _remarks.text,
      ),
      success: 'Visit booked for ${start.dateTimeLabel}',
    );
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.data;
    final s = ref.session;
    final ticket = d.ticket(widget.ticketId);
    final mine = ticket != null &&
        d.assignmentsOf(ticket.id).any((a) => a.technicianId == s.user.id && a.status == AssignmentStatus.accepted);
    final schedulable = ticket != null && (ticket.status == TicketStatus.accepted || ticket.status == TicketStatus.scheduled);

    if (ticket == null || !mine || !schedulable || !ref.can(Permission.scheduleVisit)) {
      final pending = ticket != null && d.pendingAssignmentFor(ticket.id, s.user.id) != null;
      return AppScaffold(
        title: 'Schedule visit',
        subtitle: ticket?.number,
        body: EmptyStateWidget(
          icon: Icons.event_busy_outlined,
          title: pending ? 'Accept the job first' : 'Scheduling is not available',
          message: pending
              ? 'A visit can only be booked after you accept the assignment.'
              : 'Visits are booked by the assigned technician once the job is accepted and before travel starts.',
        ),
      );
    }

    final existing = d.liveVisit(ticket.id);
    final rescheduling = existing != null && existing.status == VisitStatus.scheduled;
    final start = _start;
    final clashes = start == null ? const <Visit>[] : _clashes(start);
    final dayVisits = start == null
        ? const <Visit>[]
        : d.visitsFor(s).where((v) => v.ticketId != ticket.id && DateUtils.isSameDay(v.start, start) && v.status != VisitStatus.cancelled).toList();

    return AppScaffold.list(
      title: rescheduling ? 'Reschedule visit' : 'Schedule visit',
      subtitle: '${ticket.number} · ${d.orgName(ticket.orgId)}',
      bottomBar: PrimaryButton(label: rescheduling ? 'Save new time' : 'Book visit', onPressed: _save),
      children: [
        if (rescheduling) ...[
          AppCard(
            color: AppColors.primarySoft,
            child: Text('Current booking: ${existing.start.dateTimeLabel} – ${existing.end.timeLabel}', style: AppTypography.body),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        DateTimeField(
          label: 'Visit date and time',
          value: _start,
          firstDate: d.now,
          lastDate: d.now.add(const Duration(days: 60)),
          errorText: _error,
          onChanged: (v) => setState(() {
            _start = v;
            _error = null;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        AppDropdown<int>(
          label: 'Expected duration',
          value: _hours,
          options: [for (final h in _durations) DropdownOption(h, h == 1 ? '1 hour' : '$h hours')],
          onChanged: (v) => setState(() => _hours = v ?? 2),
        ),
        if (clashes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            color: AppColors.warningSoft,
            child: Text(
              'Overlaps ${clashes.map((v) => d.ticket(v.ticketId)?.number ?? '').join(', ')} – pick another slot.',
              style: AppTypography.body,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _remarks,
          label: 'Remarks (optional)',
          hint: 'Gate pass, parts to carry, contact person…',
          maxLines: 3,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
        if (dayVisits.isNotEmpty) ...[
          const SectionHeader('Your other visits that day'),
          for (final v in dayVisits)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ActionTile(
                icon: Icons.event_outlined,
                title: '${v.start.timeLabel} – ${v.end.timeLabel}',
                subtitle: '${d.ticket(v.ticketId)?.number} · ${d.orgName(d.ticket(v.ticketId)?.orgId)}',
                showChevron: false,
              ),
            ),
        ],
      ],
    );
  }
}
