import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../../shared/models/money.dart';
import '../../../estimates/domain/repositories/estimate_repository.dart';
import '../../../inventory/domain/repositories/inventory_repository.dart';
import '../../../payments/domain/usecases/payment_usecases.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/invoice.dart';
import '../repositories/invoice_repository.dart';

/// Builds an invoice from a ticket's real data:
///
///   Labour (hours x rate) + Visit charge + Parts used + Tax - Discount
///
/// and applies any advance payment held on the ticket.
class GenerateInvoice {
  GenerateInvoice(this._invoices, this._estimates, this._settings, this._inventory, this._allocateAdvances, this._log, this._clock);
  final InvoiceRepository _invoices;
  final EstimateRepository _estimates;
  final SettingsRepository _settings;
  final InventoryRepository _inventory;
  final AllocateAdvances _allocateAdvances;
  final LogActivity _log;
  final Clock _clock;

  Future<Invoice> call({required Session actor, required Ticket ticket, required int labourHours, int discountPaise = 0}) async {
    final existing = await _invoices.getInvoices(ticketId: ticket.id);
    if (existing.isNotEmpty) throw const RuleViolation('An invoice already exists for this ticket.');
    final billing = await _settings.getBilling();
    final usages = await _inventory.getUsages(ticketId: ticket.id);
    final parts = usages.fold<int>(0, (sum, u) => sum + u.totalPaise);
    final estimates = await _estimates.getAll(ticketId: ticket.id);
    final approved = estimates.where((e) => e.status == ApprovalStatus.approved).toList();
    final now = _clock.now();
    final invoice = await _invoices.createInvoice(Invoice(
      id: '',
      number: '',
      ticketId: ticket.id,
      orgId: ticket.orgId,
      estimateId: approved.isEmpty ? null : approved.last.id,
      charges: ChargeBreakdown.withTax(
        labourPaise: labourHours * billing.labourRatePerHourPaise,
        visitChargePaise: billing.visitChargePaise,
        partsPaise: parts,
        discountPaise: discountPaise,
        taxBasisPoints: billing.gstBasisPoints,
      ),
      issuedAt: now,
      dueAt: now.add(Duration(days: billing.paymentTermsDays)),
    ));
    final advance = await _allocateAdvances(invoice);
    await _log(
      ticketId: ticket.id,
      actorId: actor.user.id,
      kind: ActivityKind.invoice,
      message: 'Invoice ${invoice.number} generated for ${invoice.totalPaise.inr}'
          '${advance > 0 ? ' (advance of ${advance.inr} applied)' : ''}',
    );
    return invoice;
  }
}
