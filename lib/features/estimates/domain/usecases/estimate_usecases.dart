import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/money.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/estimate.dart';
import '../repositories/estimate_repository.dart';

/// Manager / supervisor prepares a quotation for client approval.
class CreateEstimate {
  CreateEstimate(this._estimates, this._tickets, this._settings, this._log, this._notify, this._audit, this._clock, this._uow);
  final EstimateRepository _estimates;
  final TicketRepository _tickets;
  final SettingsRepository _settings;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Estimate> call({
    required Session actor,
    required String ticketId,
    required int labourHours,
    required int partsPaise,
    int additionalPaise = 0,
    int discountPaise = 0,
    String? note,
  }) async {
    if (labourHours <= 0) throw const ValidationFailure('Estimate at least one labour hour.');
    if (partsPaise < 0 || additionalPaise < 0 || discountPaise < 0) throw const ValidationFailure('Amounts cannot be negative.');
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status.isTerminal) throw const RuleViolation('Closed tickets cannot be quoted.');
    final pending = (await _estimates.getAll(ticketId: ticketId)).where((e) => e.status == ApprovalStatus.pending);
    if (pending.isNotEmpty) throw const RuleViolation('There is already an estimate awaiting client approval.');
    final billing = await _settings.getBilling();
    final charges = ChargeBreakdown.withTax(
      labourPaise: labourHours * billing.labourRatePerHourPaise,
      visitChargePaise: billing.visitChargePaise,
      partsPaise: partsPaise,
      additionalPaise: additionalPaise,
      discountPaise: discountPaise,
      taxBasisPoints: billing.gstBasisPoints,
    );
    if (charges.totalPaise <= 0) throw const ValidationFailure('The estimate total must be greater than zero.');
    return _uow.run(() async {
      final estimate = await _estimates.create(Estimate(
        id: '',
        number: '',
        ticketId: ticketId,
        orgId: ticket.orgId,
        charges: charges,
        createdBy: actor.user.id,
        createdAt: _clock.now(),
        note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      ));
      await _log(
        ticketId: ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.estimate,
        message: 'Estimate ${estimate.number} of ${estimate.totalPaise.inr} sent for approval',
      );
      await _notify(
        userIds: await _notify.idsInOrg(ticket.orgId),
        type: NotificationType.approval,
        title: 'Estimate awaiting your approval',
        body: '${ticket.number}: ${estimate.totalPaise.inr}',
        ticketId: ticketId,
      );
      await _audit(actor, 'estimate.created', 'estimate', estimate.id, newValue: estimate.totalPaise.inr);
      return estimate;
    });
  }
}

/// Edit a still-pending estimate (before the client has decided).
class UpdateEstimate {
  UpdateEstimate(this._estimates, this._settings, this._log, this._audit, this._uow);
  final EstimateRepository _estimates;
  final SettingsRepository _settings;
  final LogActivity _log;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  Future<Estimate> call({
    required Session actor,
    required Estimate estimate,
    required int labourHours,
    required int partsPaise,
    int additionalPaise = 0,
    int discountPaise = 0,
    String? note,
  }) async {
    if (estimate.status != ApprovalStatus.pending) throw const RuleViolation('Only an estimate awaiting approval can be edited.');
    if (labourHours <= 0) throw const ValidationFailure('Estimate at least one labour hour.');
    final billing = await _settings.getBilling();
    final charges = ChargeBreakdown.withTax(
      labourPaise: labourHours * billing.labourRatePerHourPaise,
      visitChargePaise: billing.visitChargePaise,
      partsPaise: partsPaise,
      additionalPaise: additionalPaise,
      discountPaise: discountPaise,
      taxBasisPoints: billing.gstBasisPoints,
    );
    return _uow.run(() async {
      final updated = await _estimates.update(estimate.copyWith(charges: charges, note: note?.trim()));
      await _log(
        ticketId: estimate.ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.estimate,
        message: 'Estimate ${estimate.number} revised to ${updated.totalPaise.inr}',
      );
      await _audit(
        actor,
        'estimate.updated',
        'estimate',
        estimate.id,
        previousValue: estimate.totalPaise.inr,
        newValue: updated.totalPaise.inr,
      );
      return updated;
    });
  }
}

/// Client approves or rejects an estimate.
class DecideEstimate {
  DecideEstimate(this._estimates, this._tickets, this._log, this._notify, this._audit, this._clock, this._uow);
  final EstimateRepository _estimates;
  final TicketRepository _tickets;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Estimate> call({required Session actor, required Estimate estimate, required bool approve, String? note}) async {
    if (estimate.status != ApprovalStatus.pending) throw const RuleViolation('This estimate has already been decided.');
    if (!approve && (note == null || note.trim().isEmpty)) {
      throw const ValidationFailure('Tell us why you are rejecting the estimate.');
    }
    final ticket = await _tickets.getById(estimate.ticketId);
    return _uow.run(() async {
      final updated = await _estimates.update(estimate.copyWith(
        status: approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
        decidedAt: _clock.now(),
        note: note?.trim(),
      ));
      final verdict = approve ? 'approved' : 'rejected';
      await _log(
        ticketId: estimate.ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.estimate,
        message: 'Estimate ${estimate.number} (${estimate.totalPaise.inr}) $verdict by client',
      );
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.manager, UserRole.supervisor]),
        type: NotificationType.approval,
        title: 'Estimate $verdict',
        body: '${ticket.number}: ${estimate.totalPaise.inr}',
        ticketId: estimate.ticketId,
      );
      await _audit(actor, 'estimate.$verdict', 'estimate', estimate.id, previousValue: 'Pending', newValue: verdict, remarks: note?.trim());
      return updated;
    });
  }
}
