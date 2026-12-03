import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/ticket_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/repositories/assignment_repository.dart';
import '../../../assignments/domain/usecases/assignment_guard.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../estimates/domain/repositories/estimate_repository.dart';
import '../../../invoices/domain/usecases/invoice_usecases.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../payments/domain/usecases/payment_usecases.dart';
import '../../../payments/domain/repositories/payment_repository.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../scheduling/domain/repositories/scheduling_repository.dart';
import '../../../service_activity/domain/repositories/service_activity_repository.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/update_ticket_status.dart';
import '../../../workforce/domain/repositories/workforce_repository.dart';
import '../entities/closure_report.dart';
import '../repositories/closure_repository.dart';

/// Technician submits the closure report once the repair is completed.
///
/// Closure needs: resolution, work performed, engineer remarks, labour
/// hours and the completion date. When the workflow rule is on, at least
/// one "after" photo is required too. Spare parts and images come from the
/// ticket's own records.
class SubmitClosureReport {
  SubmitClosureReport(this._closures, this._tickets, this._service, this._settings, this._guard, this._updateStatus,
      this._notify, this._clock, this._uow);
  final ClosureRepository _closures;
  final TicketRepository _tickets;
  final ServiceActivityRepository _service;
  final SettingsRepository _settings;
  final AssignmentGuard _guard;
  final UpdateTicketStatus _updateStatus;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<ClosureReport> call({
    required Session actor,
    required String ticketId,
    required String summary,
    required String rootCause,
    required String resolution,
    required String workPerformed,
    required String remarks,
    required int labourHours,
    DateTime? completedAt,
  }) async {
    final missing = <String>[
      if (summary.trim().isEmpty) 'summary',
      if (rootCause.trim().isEmpty) 'root cause',
      if (resolution.trim().isEmpty) 'resolution',
      if (workPerformed.trim().isEmpty) 'work performed',
      if (remarks.trim().isEmpty) 'remarks',
    ];
    if (missing.isNotEmpty) throw ValidationFailure('Please complete: ${missing.join(', ')}.');
    if (labourHours <= 0) throw const ValidationFailure('Record the labour hours spent on this job.');

    await _guard.requireAssignedEngineer(actor, ticketId);
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status != TicketStatus.repairCompleted) {
      throw const RuleViolation('Mark the repair as completed before submitting a closure report.');
    }
    final rules = await _settings.getWorkflow();
    if (rules.requireClosureImages) {
      final evidence = await _service.getEvidence(ticketId: ticketId);
      if (!evidence.any((e) => e.phase == EvidencePhase.after)) {
        throw const RuleViolation('Add at least one "after" photo as service evidence.');
      }
    }

    return _uow.run(() async {
      final now = _clock.now();
      final report = await _closures.save(ClosureReport(
        ticketId: ticketId,
        summary: summary.trim(),
        rootCause: rootCause.trim(),
        resolution: resolution.trim(),
        workPerformed: workPerformed.trim(),
        remarks: remarks.trim(),
        labourHours: labourHours,
        completedAt: completedAt ?? now,
        submittedBy: actor.user.id,
        submittedAt: now,
      ));
      await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.pendingClosure, message: 'Closure report submitted for approval');
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.manager, UserRole.supervisor]),
        type: NotificationType.approval,
        title: 'Closure awaiting approval',
        body: '${ticket.number} – ${ticket.title}',
        ticketId: ticketId,
      );
      return report;
    });
  }
}

/// Manager / supervisor approves or returns a closure.
///
/// Approval requires an approved estimate (when one exists and the workflow
/// rule is on), closes the ticket, completes the assignment and visit,
/// generates the invoice (applying any advance) and notifies client and
/// engineer.
class DecideClosure {
  DecideClosure(this._closures, this._tickets, this._estimates, this._settings, this._assignments, this._visits,
      this._workforce, this._payments, this._updateStatus, this._generateInvoice, this._notify, this._audit, this._clock, this._uow);
  final ClosureRepository _closures;
  final TicketRepository _tickets;
  final EstimateRepository _estimates;
  final SettingsRepository _settings;
  final AssignmentRepository _assignments;
  final SchedulingRepository _visits;
  final WorkforceRepository _workforce;
  final PaymentRepository _payments;
  final UpdateTicketStatus _updateStatus;
  final GenerateInvoice _generateInvoice;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<ClosureReport> approve({required Session actor, required String ticketId}) async {
    final report = await _pending(ticketId);
    final rules = await _settings.getWorkflow();
    if (rules.requireEstimateBeforeClosure) {
      final estimates = await _estimates.getAll(ticketId: ticketId);
      if (estimates.isNotEmpty && !estimates.any((e) => e.status == ApprovalStatus.approved)) {
        throw const RuleViolation('The client has not approved the estimate yet, so this ticket cannot be closed.');
      }
    }
    final ticket = await _tickets.getById(ticketId);

    return _uow.run(() async {
      final now = _clock.now();
      final updated = await _closures.save(report.copyWith(
        status: ApprovalStatus.approved,
        decidedBy: actor.user.id,
        decidedAt: now,
        verified: true,
      ));
      await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.closed, message: 'Closure approved – ticket closed');

      for (final a in await _assignments.getAll(ticketId: ticketId)) {
        if (a.status == AssignmentStatus.accepted) {
          await _assignments.update(a.copyWith(status: AssignmentStatus.completed));
          final profile = await _workforce.getProfile(a.technicianId);
          await _workforce.update(profile.copyWith(
            availability: TechnicianAvailability.available,
            jobsCompleted: profile.jobsCompleted + 1,
          ));
        }
      }
      for (final v in await _visits.getVisits(ticketId: ticketId)) {
        if (v.status == VisitStatus.arrived || v.status == VisitStatus.enRoute) {
          await _visits.update(v.copyWith(status: VisitStatus.completed, completedAt: now));
        }
      }

      final invoice = await _generateInvoice(actor: actor, ticket: ticket, labourHours: report.labourHours);
      final ledger = await loadLedger(_payments, ticketId: ticketId, invoiceId: invoice.id);
      await _notify(
        userIds: await _notify.idsInOrg(ticket.orgId),
        type: NotificationType.payment,
        title: 'Invoice ${invoice.number} issued',
        body: 'Amount due ${ledger.outstanding(invoice).inr} (due ${invoice.dueAt.dateLabel}).',
        ticketId: ticketId,
      );
      await _notify(
        userIds: [
          ...await _notify.idsInOrg(ticket.orgId),
          report.submittedBy,
        ],
        type: NotificationType.ticket,
        title: 'Ticket ${ticket.number} closed',
        body: 'Please share your feedback on the service.',
        ticketId: ticketId,
      );
      await _audit(actor, 'closure.approved', 'ticket', ticketId, previousValue: 'Pending closure', newValue: 'Closed');
      return updated;
    });
  }

  Future<ClosureReport> reject({required Session actor, required String ticketId, required String note}) async {
    if (note.trim().isEmpty) throw const ValidationFailure('A reason is required to return a closure report.');
    final report = await _pending(ticketId);
    final ticket = await _tickets.getById(ticketId);
    return _uow.run(() async {
      final updated = await _closures.save(report.copyWith(
        status: ApprovalStatus.rejected,
        decidedBy: actor.user.id,
        decidedAt: _clock.now(),
        decisionNote: note.trim(),
      ));
      await _updateStatus(actor: actor, ticketId: ticketId, to: TicketStatus.inProgress, message: 'Closure returned: ${note.trim()}');
      await _notify(
        userIds: [report.submittedBy],
        type: NotificationType.approval,
        title: 'Closure returned',
        body: '${ticket.number}: ${note.trim()}',
        ticketId: ticketId,
      );
      await _audit(actor, 'closure.rejected', 'ticket', ticketId, remarks: note.trim());
      return updated;
    });
  }

  Future<ClosureReport> _pending(String ticketId) async {
    final report = await _closures.forTicket(ticketId);
    if (report == null || report.status != ApprovalStatus.pending) {
      throw const RuleViolation('There is no closure report awaiting approval for this ticket.');
    }
    return report;
  }
}
