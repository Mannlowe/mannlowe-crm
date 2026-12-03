import '../../../../core/errors/failures.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../assignments/domain/usecases/assignment_guard.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/part_usage.dart';
import '../entities/spare_part.dart';
import '../repositories/inventory_repository.dart';

/// Fires the low-stock alert exactly when stock crosses the reorder level.
Future<void> notifyIfLow(NotifyUsers notify, SparePart before, SparePart after) async {
  if (!before.lowStock && after.lowStock) {
    await notify(
      userIds: await notify.idsWithRole([UserRole.manager, UserRole.admin]),
      type: NotificationType.inventory,
      title: 'Low stock: ${after.sku}',
      body: '${after.name} – ${after.stock} left (reorder at ${after.reorderLevel}).',
    );
  }
}

/// Consume a spare on a job: checks stock, decrements it, records the usage
/// (part number, quantity, unit, remarks) at the current unit price and tells
/// admins a part was added.
class AddPartToJob {
  AddPartToJob(this._inventory, this._tickets, this._settings, this._guard, this._log, this._notify, this._clock, this._uow);
  final InventoryRepository _inventory;
  final TicketRepository _tickets;
  final SettingsRepository _settings;
  final AssignmentGuard _guard;
  final LogActivity _log;
  final NotifyUsers _notify;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<PartUsage> call({
    required Session actor,
    required String ticketId,
    required String partId,
    required int quantity,
    String remarks = '',
  }) async {
    if (quantity <= 0) throw const ValidationFailure('Quantity must be at least 1.');
    await _guard.requireAssignedEngineer(actor, ticketId);
    final ticket = await _tickets.getById(ticketId);
    if (!ticket.status.allowsSiteWork) {
      throw const RuleViolation('Spare parts can be added once the technician is on site.');
    }
    final rules = await _settings.getWorkflow();
    if (rules.requirePartRemarks && remarks.trim().isEmpty) {
      throw const ValidationFailure('Add remarks for the spare part (required by workflow settings).');
    }
    final part = await _inventory.getPart(partId);
    if (quantity > part.stock) {
      throw RuleViolation('Only ${part.stock} ${part.unit} of ${part.name} in stock.');
    }
    return _uow.run(() async {
      final after = await _inventory.updatePart(part.copyWith(stock: part.stock - quantity));
      // KT 15.7: avoid duplicate lines - the same part on a job adds up.
      final existing = (await _inventory.getUsages(ticketId: ticketId)).where((u) => u.partId == partId).firstOrNull;
      final line = PartUsage(
        id: existing?.id ?? '',
        ticketId: ticketId,
        partId: partId,
        quantity: (existing?.quantity ?? 0) + quantity,
        unit: part.unit,
        unitPricePaise: part.unitPricePaise,
        addedBy: actor.user.id,
        at: _clock.now(),
        remarks: [existing?.remarks ?? '', remarks.trim()].where((r) => r.isNotEmpty).join('; '),
      );
      final usage = existing == null ? await _inventory.addUsage(line) : await _inventory.updateUsage(line);
      await _log(
        ticketId: ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.parts,
        message: 'Added $quantity × ${part.name} (${part.sku})',
      );
      await _notify(
        userIds: await _notify.idsWithRole([UserRole.admin]),
        type: NotificationType.inventory,
        title: 'Spare part added to ${ticket.number}',
        body: '${actor.user.name} used $quantity × ${part.name}.',
        ticketId: ticketId,
      );
      await notifyIfLow(_notify, part, after);
      return usage;
    });
  }
}

/// Admin inventory configuration (stock level, reorder point, price).
class AdjustPart {
  AdjustPart(this._inventory, this._notify, this._audit, this._uow);
  final InventoryRepository _inventory;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final UnitOfWork _uow;

  Future<SparePart> call({required Session actor, required String partId, int? stock, int? reorderLevel, int? unitPricePaise}) async {
    if ((stock ?? 0) < 0 || (reorderLevel ?? 0) < 0 || (unitPricePaise ?? 0) < 0) {
      throw const ValidationFailure('Values cannot be negative.');
    }
    final part = await _inventory.getPart(partId);
    return _uow.run(() async {
      final updated = await _inventory.updatePart(part.copyWith(stock: stock, reorderLevel: reorderLevel, unitPricePaise: unitPricePaise));
      await notifyIfLow(_notify, part, updated);
      await _audit(
        actor,
        'inventory.part_updated',
        'part',
        partId,
        previousValue: 'stock ${part.stock}, reorder ${part.reorderLevel}, price ${part.unitPricePaise}',
        newValue: 'stock ${updated.stock}, reorder ${updated.reorderLevel}, price ${updated.unitPricePaise}',
      );
      return updated;
    });
  }
}
