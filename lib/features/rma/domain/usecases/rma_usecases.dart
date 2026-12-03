import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/usecases/assignment_guard.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../inventory/domain/repositories/inventory_repository.dart';
import '../../../inventory/domain/usecases/inventory_usecases.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../../../tickets/domain/usecases/save_attachments.dart';
import '../entities/rma_request.dart';
import '../repositories/rma_repository.dart';

/// Raise an RMA: product (the ticket's asset) + faulty component + reason,
/// optional remarks and attachments.
class RaiseRma {
  RaiseRma(this._rma, this._tickets, this._inventory, this._guard, this._saveAttachments, this._log, this._notify,
      this._audit, this._clock, this._uow);
  final RmaRepository _rma;
  final TicketRepository _tickets;
  final InventoryRepository _inventory;
  final AssignmentGuard _guard;
  final SaveAttachments _saveAttachments;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<RmaRequest> call({
    required Session actor,
    required String ticketId,
    required String partId,
    required int quantity,
    required String reason,
    String remarks = '',
    List<AttachmentDraft> attachments = const [],
  }) async {
    if (quantity <= 0) throw const ValidationFailure('Quantity must be at least 1.');
    if (reason.trim().length < 5) throw const ValidationFailure('Describe the fault so the return can be assessed.');
    await _guard.requireAssignedEngineer(actor, ticketId);
    final ticket = await _tickets.getById(ticketId);
    if (ticket.status.isTerminal) throw const RuleViolation('RMA requests need an open ticket.');
    final part = await _inventory.getPart(partId);

    return _uow.run(() async {
      final rma = await _rma.create(RmaRequest(
        id: '',
        number: '',
        ticketId: ticketId,
        assetId: ticket.assetId,
        partId: partId,
        quantity: quantity,
        reason: reason.trim(),
        remarks: remarks.trim(),
        requestedBy: actor.user.id,
        createdAt: _clock.now(),
      ));
      if (attachments.isNotEmpty) {
        await _saveAttachments(
          uploadedBy: actor.user.id,
          ownerType: AttachmentOwner.rma,
          ownerId: rma.id,
          ticketId: ticketId,
          drafts: attachments,
        );
      }
      await _log(ticketId: ticketId, actorId: actor.user.id, kind: ActivityKind.rma, message: '${rma.number} requested for $quantity × ${part.name}');
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.supervisor, UserRole.admin]),
        type: NotificationType.approval,
        title: 'RMA awaiting approval',
        body: '${rma.number} – $quantity × ${part.name} (${ticket.number})',
        ticketId: ticketId,
      );
      await _audit(actor, 'rma.requested', 'rma', rma.id, newValue: rma.number);
      return rma;
    });
  }
}

/// Approve or reject an RMA. Approval reserves replacement stock, which is
/// what links RMA and inventory: no stock, no approval.
class DecideRma {
  DecideRma(this._rma, this._inventory, this._log, this._notify, this._audit, this._uow);
  final RmaRepository _rma;
  final InventoryRepository _inventory;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  Future<RmaRequest> call({required Session actor, required RmaRequest rma, required bool approve, String? note}) async {
    if (rma.status != RmaStatus.requested) throw const RuleViolation('This RMA has already been decided.');
    if (!approve && (note == null || note.trim().isEmpty)) {
      throw const ValidationFailure('A reason is required to reject an RMA.');
    }
    final part = await _inventory.getPart(rma.partId);
    if (approve && part.stock < rma.quantity) {
      throw RuleViolation('Only ${part.stock} ${part.unit} of ${part.name} in stock – not enough for this replacement.');
    }
    return _uow.run(() async {
      if (approve) {
        final after = await _inventory.updatePart(part.copyWith(stock: part.stock - rma.quantity));
        await notifyIfLow(_notify, part, after);
      }
      final updated = await _rma.update(rma.copyWith(
        status: approve ? RmaStatus.approved : RmaStatus.rejected,
        decidedBy: actor.user.id,
        decisionNote: note?.trim(),
      ));
      final verdict = approve ? 'approved' : 'rejected';
      await _log(ticketId: rma.ticketId, actorId: actor.user.id, kind: ActivityKind.rma, message: '${rma.number} $verdict');
      await _notify(
        userIds: [rma.requestedBy],
        type: NotificationType.approval,
        title: '${rma.number} $verdict',
        body: note?.trim().isNotEmpty == true ? note!.trim() : 'Replacement ${approve ? 'reserved' : 'declined'}.',
        ticketId: rma.ticketId,
      );
      await _audit(actor, 'rma.$verdict', 'rma', rma.id, previousValue: 'Requested', newValue: verdict, remarks: note?.trim());
      return updated;
    });
  }
}

/// approved -> in transit -> completed.
class AdvanceRma {
  AdvanceRma(this._rma, this._log, this._audit, this._uow);
  final RmaRepository _rma;
  final LogActivity _log;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  Future<RmaRequest> call({required Session actor, required RmaRequest rma}) async {
    final next = switch (rma.status) {
      RmaStatus.approved => RmaStatus.shipped,
      RmaStatus.shipped => RmaStatus.completed,
      _ => throw const RuleViolation('Only approved or in-transit RMAs can be advanced.'),
    };
    return _uow.run(() async {
      final updated = await _rma.update(rma.copyWith(status: next));
      await _log(ticketId: rma.ticketId, actorId: actor.user.id, kind: ActivityKind.rma, message: '${rma.number} ${next.label.toLowerCase()}');
      await _audit(actor, 'rma.${next.name}', 'rma', rma.id, previousValue: rma.status.label, newValue: next.label);
      return updated;
    });
  }
}
