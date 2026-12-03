import '../../../../core/errors/failures.dart';
import '../../../../core/extensions/formatters.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/unit_of_work.dart';
import '../../../../shared/enums/payment_enums.dart';
import '../../../../shared/enums/user_role.dart';
import '../../../../shared/enums/workflow_enums.dart';
import '../../../audit_logs/domain/usecases/record_audit.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../../../invoices/domain/repositories/invoice_repository.dart';
import '../../../notifications/domain/usecases/notify_users.dart';
import '../../../role_management/domain/entities/session.dart';
import '../../../tickets/domain/repositories/ticket_repository.dart';
import '../../../tickets/domain/usecases/log_activity.dart';
import '../entities/payment_allocation.dart';
import '../entities/payment_transaction.dart';
import '../entities/refund.dart';
import '../repositories/payment_repository.dart';
import 'payment_calculator.dart';

/// What the simulated gateway does with a payment attempt (chosen in the UI).
enum PaymentOutcome { success, failure, pending }

PaymentStatus _statusFor(PaymentOutcome o) => switch (o) {
      PaymentOutcome.success => PaymentStatus.paid,
      PaymentOutcome.failure => PaymentStatus.failed,
      PaymentOutcome.pending => PaymentStatus.pending,
    };

/// Everything needed to price a ticket's payments.
Future<PaymentLedger> loadLedger(PaymentRepository repo, {String? ticketId, String? invoiceId}) async {
  final payments = await repo.getPayments(ticketId: ticketId);
  final allocations = await repo.getAllocations(invoiceId: invoiceId);
  final refunds = await repo.getRefunds(invoiceId: invoiceId);
  // Advance refunds have no invoice: fetch those by payment when needed.
  final extra = <Refund>[];
  for (final p in payments.where((p) => p.invoiceId == null)) {
    extra.addAll((await repo.getRefunds(paymentId: p.id)).where((r) => r.invoiceId == null));
  }
  return PaymentLedger(payments: payments, allocations: allocations, refunds: [...refunds, ...extra]);
}

/// Records a simulated payment against an invoice. Nothing ever reaches a
/// real UPI / card network: every transaction carries a `DEMO-` reference.
/// Only a successful payment is allocated, so failed / pending ones never
/// reduce the outstanding amount.
class RecordPayment {
  RecordPayment(this._payments, this._invoices, this._log, this._notify, this._audit, this._clock, this._uow);
  final PaymentRepository _payments;
  final InvoiceRepository _invoices;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<PaymentTransaction> call({
    required Session actor,
    required String invoiceId,
    required int amountPaise,
    required PaymentMethod method,
    required PaymentOutcome outcome,
  }) async {
    final invoice = await _invoices.getInvoice(invoiceId);
    final ledger = await loadLedger(_payments, ticketId: invoice.ticketId, invoiceId: invoiceId);
    final outstanding = ledger.outstanding(invoice);
    if (outstanding == 0) throw const RuleViolation('This invoice is already fully paid.');
    if (amountPaise <= 0) throw const ValidationFailure('Enter an amount greater than zero.');
    if (amountPaise > outstanding) throw ValidationFailure('The amount cannot exceed the outstanding ${outstanding.inr}.');

    return _uow.run(() async {
      final now = _clock.now();
      final txn = await _payments.createPayment(PaymentTransaction(
        id: '',
        orgId: invoice.orgId,
        ticketId: invoice.ticketId,
        invoiceId: invoiceId,
        amountPaise: amountPaise,
        method: method,
        status: _statusFor(outcome),
        kind: amountPaise == outstanding ? PaymentKind.full : PaymentKind.partial,
        createdAt: now,
        reference: 'DEMO-TXN-',
        payerId: actor.user.id,
        failureReason: outcome == PaymentOutcome.failure ? 'Declined by demo gateway' : null,
      ));
      if (outcome == PaymentOutcome.success) {
        await _payments.createAllocation(PaymentAllocation(
          id: '',
          paymentId: txn.id,
          invoiceId: invoiceId,
          amountPaise: amountPaise,
          at: now,
        ));
        await _log(
          ticketId: invoice.ticketId,
          actorId: actor.user.id,
          kind: ActivityKind.payment,
          message: 'Payment of ${amountPaise.inr} received (${txn.reference})',
        );
        await _notify(
          userIds: await _notify.idsWithRole([UserRole.manager, UserRole.admin]),
          type: NotificationType.payment,
          title: 'Payment received',
          body: '${amountPaise.inr} against ${invoice.number} (DEMO)',
          ticketId: invoice.ticketId,
        );
      } else if (outcome == PaymentOutcome.failure) {
        await _log(
          ticketId: invoice.ticketId,
          actorId: actor.user.id,
          kind: ActivityKind.payment,
          message: 'Payment attempt of ${amountPaise.inr} failed (DEMO)',
        );
      }
      await _audit(actor, 'payment.${txn.status.name}', 'payment', txn.id, newValue: amountPaise.inr);
      return txn;
    });
  }
}

/// Advance payment taken before the invoice exists. It is held as credit on
/// the ticket and allocated automatically when the invoice is generated.
class RecordAdvancePayment {
  RecordAdvancePayment(this._payments, this._tickets, this._invoices, this._log, this._notify, this._audit, this._clock, this._uow);
  final PaymentRepository _payments;
  final TicketRepository _tickets;
  final InvoiceRepository _invoices;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<PaymentTransaction> call({
    required Session actor,
    required String ticketId,
    required int amountPaise,
    required PaymentMethod method,
    required PaymentOutcome outcome,
  }) async {
    if (amountPaise <= 0) throw const ValidationFailure('Enter an amount greater than zero.');
    final ticket = await _tickets.getById(ticketId);
    if ((await _invoices.getInvoices(ticketId: ticketId)).isNotEmpty) {
      throw const RuleViolation('An invoice already exists for this ticket – pay the invoice instead.');
    }
    if (ticket.status.isTerminal) throw const RuleViolation('Advance payments need an open ticket.');
    return _uow.run(() async {
      final txn = await _payments.createPayment(PaymentTransaction(
        id: '',
        orgId: ticket.orgId,
        ticketId: ticketId,
        amountPaise: amountPaise,
        method: method,
        status: _statusFor(outcome),
        kind: PaymentKind.advance,
        createdAt: _clock.now(),
        reference: 'DEMO-TXN-',
        payerId: actor.user.id,
        failureReason: outcome == PaymentOutcome.failure ? 'Declined by demo gateway' : null,
      ));
      if (outcome == PaymentOutcome.success) {
        await _log(
          ticketId: ticketId,
          actorId: actor.user.id,
          kind: ActivityKind.payment,
          message: 'Advance of ${amountPaise.inr} received (${txn.reference})',
        );
        await _notify(
          userIds: await _notify.idsWithRole([UserRole.manager, UserRole.admin]),
          type: NotificationType.payment,
          title: 'Advance received',
          body: '${amountPaise.inr} on ${ticket.number} (DEMO)',
          ticketId: ticketId,
        );
      }
      await _audit(actor, 'payment.advance.${txn.status.name}', 'payment', txn.id, newValue: amountPaise.inr);
      return txn;
    });
  }
}

/// Applies a ticket's unallocated advance money to a freshly issued invoice.
class AllocateAdvances {
  AllocateAdvances(this._payments, this._clock);
  final PaymentRepository _payments;
  final Clock _clock;

  /// Returns the total amount applied.
  Future<int> call(Invoice invoice) async {
    final ledger = await loadLedger(_payments, ticketId: invoice.ticketId, invoiceId: invoice.id);
    var remaining = ledger.outstanding(invoice);
    var applied = 0;
    for (final p in ledger.payments.where((p) => p.kind == PaymentKind.advance && p.status == PaymentStatus.paid)) {
      if (remaining <= 0) break;
      final free = ledger.unallocated(p);
      if (free <= 0) continue;
      final take = free < remaining ? free : remaining;
      await _payments.createAllocation(PaymentAllocation(
        id: '',
        paymentId: p.id,
        invoiceId: invoice.id,
        amountPaise: take,
        at: _clock.now(),
      ));
      if (p.invoiceId == null) await _payments.updatePayment(p.copyWith(invoiceId: invoice.id));
      remaining -= take;
      applied += take;
    }
    return applied;
  }
}

/// Manager settles a pending transaction as received or failed.
class ResolvePendingPayment {
  ResolvePendingPayment(this._payments, this._invoices, this._log, this._audit, this._clock, this._uow);
  final PaymentRepository _payments;
  final InvoiceRepository _invoices;
  final LogActivity _log;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<PaymentTransaction> call({required Session actor, required PaymentTransaction txn, required bool received}) async {
    if (txn.status != PaymentStatus.pending) throw const RuleViolation('Only pending payments can be resolved.');
    final Invoice? invoice = txn.invoiceId == null ? null : await _invoices.getInvoice(txn.invoiceId!);
    if (received && invoice != null) {
      final ledger = await loadLedger(_payments, ticketId: txn.ticketId, invoiceId: invoice.id);
      if (txn.amountPaise > ledger.outstanding(invoice)) {
        throw const RuleViolation('This payment is larger than what is now outstanding.');
      }
    }
    return _uow.run(() async {
      final updated = await _payments.updatePayment(txn.copyWith(
        status: received ? PaymentStatus.paid : PaymentStatus.failed,
        failureReason: received ? null : 'Not received (demo)',
      ));
      if (received && invoice != null) {
        await _payments.createAllocation(PaymentAllocation(
          id: '',
          paymentId: txn.id,
          invoiceId: invoice.id,
          amountPaise: txn.amountPaise,
          at: _clock.now(),
        ));
      }
      await _log(
        ticketId: txn.ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.payment,
        message: received ? 'Pending payment of ${txn.amountPaise.inr} confirmed' : 'Pending payment of ${txn.amountPaise.inr} marked failed',
      );
      await _audit(actor, 'payment.${received ? 'confirmed' : 'failed'}', 'payment', txn.id, previousValue: 'Pending', newValue: updated.status.label);
      return updated;
    });
  }
}

/// Refund against an original successful payment. Always traceable: the
/// refund record carries the payment id (and invoice id, when allocated).
class RefundPayment {
  RefundPayment(this._payments, this._log, this._notify, this._audit, this._clock, this._uow);
  final PaymentRepository _payments;
  final LogActivity _log;
  final NotifyUsers _notify;
  final RecordAudit _audit;
  final Clock _clock;
  final UnitOfWork _uow;

  Future<Refund> call({
    required Session actor,
    required PaymentTransaction original,
    required int amountPaise,
    required String reason,
  }) async {
    if (!original.status.countsAsReceived) throw const RuleViolation('Only successful payments can be refunded.');
    if (reason.trim().length < 3) throw const ValidationFailure('Give a reason for the refund.');
    final ledger = await loadLedger(_payments, ticketId: original.ticketId);
    final refunds = await _payments.getRefunds(paymentId: original.id);
    final refundable = PaymentLedger(payments: ledger.payments, allocations: ledger.allocations, refunds: refunds).refundable(original);
    if (amountPaise <= 0) throw const ValidationFailure('Enter a refund amount greater than zero.');
    if (amountPaise > refundable) throw ValidationFailure('At most ${refundable.inr} can still be refunded on this payment.');

    return _uow.run(() async {
      final refund = await _payments.createRefund(Refund(
        id: '',
        paymentId: original.id,
        invoiceId: original.invoiceId,
        amountPaise: amountPaise,
        reason: reason.trim(),
        issuedBy: actor.user.id,
        createdAt: _clock.now(),
        reference: 'DEMO-RFND-',
      ));
      if (amountPaise == refundable && original.status != PaymentStatus.refunded) {
        await _payments.updatePayment(original.copyWith(status: PaymentStatus.refunded));
      }
      await _log(
        ticketId: original.ticketId,
        actorId: actor.user.id,
        kind: ActivityKind.payment,
        message: 'Refund of ${amountPaise.inr} issued against ${original.reference} (DEMO)',
      );
      await _notify(
        userIds: await _notify.idsInOrg(original.orgId),
        type: NotificationType.payment,
        title: 'Refund issued',
        body: '${amountPaise.inr} refunded (${refund.reference})',
        ticketId: original.ticketId,
      );
      await _audit(
        actor,
        'payment.refunded',
        'payment',
        original.id,
        newValue: amountPaise.inr,
        remarks: reason.trim(),
      );
      return refund;
    });
  }
}
