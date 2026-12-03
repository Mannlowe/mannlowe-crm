import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/usecases/assignment_guard.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/evidence.dart';
import '../entities/job_expense.dart';
import '../entities/work_log.dart';
import '../repositories/service_activity_repository.dart';

Future<Ticket> _requireSiteWork(TicketRepository tickets, String ticketId, String what) async {
  final t = await tickets.getById(ticketId);
  if (!t.status.allowsSiteWork) {
    throw RuleViolation('$what can be recorded once the technician is on site.');
  }
  return t;
}

/// Inspection, diagnosis, repair and note entries made on site.
class AddWorkLog {
  AddWorkLog(this._repo, this._tickets, this._guard, this._log, this._clock, this._uow);
  final ServiceActivityRepository _repo;
  final TicketRepository _tickets;
  final AssignmentGuard _guard;
  final LogActivity _log;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<WorkLog> call({required Session actor, required String ticketId, required WorkLogKind kind, required String text}) async {
    if (text.trim().isEmpty) throw const ValidationFailure('Enter the details for this entry.');
    await _guard.requireAssignedEngineer(actor, ticketId);
    await _requireSiteWork(_tickets, ticketId, 'Service activity');
    return _uow.run(() async {
      final log = await _repo.addWorkLog(WorkLog(
        id: '',
        ticketId: ticketId,
        technicianId: actor.user.id,
        kind: kind,
        text: text.trim(),
        at: _clock.now(),
      ));
      await _log(ticketId: ticketId, actorId: actor.user.id, kind: ActivityKind.work, message: '${kind.label} recorded');
      return log;
    });
  }
}

/// Before / during / after photo evidence (placeholder tiles in the prototype).
class AddEvidence {
  AddEvidence(this._repo, this._tickets, this._guard, this._log, this._clock, this._uow);
  final ServiceActivityRepository _repo;
  final TicketRepository _tickets;
  final AssignmentGuard _guard;
  final LogActivity _log;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Evidence> call({required Session actor, required String ticketId, required EvidencePhase phase, required String caption}) async {
    await _guard.requireAssignedEngineer(actor, ticketId);
    final ticket = await _tickets.getById(ticketId);
    if (!ticket.status.allowsEvidence) {
      throw const RuleViolation('Photos can be added once the technician is on site.');
    }
    return _uow.run(() async {
      final now = _clock.now();
      final existing = await _repo.getEvidence(ticketId: ticketId);
      final e = await _repo.addEvidence(Evidence(
        id: '',
        ticketId: ticketId,
        phase: phase,
        caption: caption.trim().isEmpty ? '${phase.label} photo' : caption.trim(),
        uploadedBy: actor.user.id,
        at: now,
        seed: existing.length * 7 + now.minute,
      ));
      await _log(ticketId: ticketId, actorId: actor.user.id, kind: ActivityKind.evidence, message: '${phase.label} photo added');
      return e;
    });
  }
}

class SubmitExpense {
  SubmitExpense(this._repo, this._tickets, this._guard, this._log, this._notify, this._clock, this._uow);
  final ServiceActivityRepository _repo;
  final TicketRepository _tickets;
  final AssignmentGuard _guard;
  final LogActivity _log;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<JobExpense> call({
    required Session actor,
    required String ticketId,
    required ExpenseCategory category,
    required int amountPaise,
    required String note,
  }) async {
    if (amountPaise <= 0) throw const ValidationFailure('Enter an expense amount greater than zero.');
    if (note.trim().isEmpty) throw const ValidationFailure('Add a short note describing the expense.');
    await _guard.requireAssignedEngineer(actor, ticketId);
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status.isTerminal) throw const RuleViolation('Expenses cannot be added to a closed ticket.');
    return _uow.run(() async {
      final e = await _repo.addExpense(JobExpense(
        id: '',
        ticketId: ticketId,
        technicianId: actor.user.id,
        category: category,
        amountPaise: amountPaise,
        note: note.trim(),
        at: _clock.now(),
      ));
      await _log(ticketId: ticketId, actorId: actor.user.id, kind: ActivityKind.expense, message: '${category.label} expense of ${amountPaise.inr} submitted');
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.manager, UserRole.supervisor]),
        type: NotificationType.approval,
        title: 'Expense awaiting approval',
        body: '${actor.user.name}: ${amountPaise.inr} (${category.label}) on ${ticket.number}',
        ticketId: ticketId,
      );
      return e;
    });
  }
}

class DecideExpense {
  DecideExpense(this._repo, this._log, this._notify, this._audit, this._uow);
  final ServiceActivityRepository _repo;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  Future<JobExpense> call({required Session actor, required JobExpense expense, required bool approve}) async {
    if (expense.status != ApprovalStatus.pending) throw const RuleViolation('This expense has already been decided.');
    return _uow.run(() async {
      final updated = await _repo.updateExpense(expense.copyWith(
        status: approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
        decidedBy: actor.user.id,
      ));
      final verdict = approve ? 'approved' : 'rejected';
      await _log(ticketId: expense.ticketId, actorId: actor.user.id, kind: ActivityKind.expense, message: 'Expense of ${expense.amountPaise.inr} $verdict');
      await _notify(
        userIds: [expense.technicianId],
        type: NotificationType.approval,
        title: 'Expense $verdict',
        body: '${expense.amountPaise.inr} – ${expense.note}',
        ticketId: expense.ticketId,
      );
      await _audit(actor, 'expense.$verdict', 'expense', expense.id, previousValue: 'Pending', newValue: verdict);
      return updated;
    });
  }
}
