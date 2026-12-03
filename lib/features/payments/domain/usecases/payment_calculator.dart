import '../../../../shared/enums/payment_enums.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../entities/payment_allocation.dart';
import '../entities/payment_transaction.dart';
import '../entities/refund.dart';

/// Pure payment maths over integer paise - the single implementation of
///
///   Invoice Total = Labour + Visit Charges + Parts + Tax - Discount   (see ChargeBreakdown)
///   Outstanding   = Invoice Total - Successful Payment Allocations     (net of refunds)
///
/// Only allocations of payments that actually reached us (paid / refunded)
/// count. Failed and pending payments never change the paid amount.
class PaymentLedger {
  const PaymentLedger({this.payments = const [], this.allocations = const [], this.refunds = const []});

  final List<PaymentTransaction> payments;
  final List<PaymentAllocation> allocations;
  final List<Refund> refunds;

  PaymentTransaction? _payment(String id) {
    for (final p in payments) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Σ allocations to [invoiceId] whose payment succeeded.
  int allocatedTo(String invoiceId) => allocations.where((a) {
        if (a.invoiceId != invoiceId) return false;
        final p = _payment(a.paymentId);
        return p != null && p.status.countsAsReceived;
      }).fold(0, (s, a) => s + a.amountPaise);

  int refundedOn(String invoiceId) =>
      refunds.where((r) => r.invoiceId == invoiceId).fold(0, (s, r) => s + r.amountPaise);

  /// Money kept against the invoice: allocations minus refunds.
  int netPaid(String invoiceId) => allocatedTo(invoiceId) - refundedOn(invoiceId);

  int outstanding(Invoice invoice) {
    final left = invoice.totalPaise - netPaid(invoice.id);
    return left < 0 ? 0 : left;
  }

  PaymentStatus statusOf(Invoice invoice) {
    final net = netPaid(invoice.id);
    if (invoice.totalPaise > 0 && net >= invoice.totalPaise) return PaymentStatus.paid;
    if (net > 0) return PaymentStatus.partial;
    if (allocatedTo(invoice.id) > 0 && refundedOn(invoice.id) > 0) return PaymentStatus.refunded;
    return PaymentStatus.pending;
  }

  /// Part of [payment] that can still be refunded.
  int refundable(PaymentTransaction payment) {
    if (!payment.status.countsAsReceived) return 0;
    final already = refunds.where((r) => r.paymentId == payment.id).fold(0, (s, r) => s + r.amountPaise);
    final left = payment.amountPaise - already;
    return left < 0 ? 0 : left;
  }

  /// Part of a successful payment not yet applied to any invoice (advances).
  int unallocated(PaymentTransaction payment) {
    if (!payment.status.countsAsReceived) return 0;
    final applied = allocations.where((a) => a.paymentId == payment.id).fold(0, (s, a) => s + a.amountPaise);
    final returned = refunds
        .where((r) => r.paymentId == payment.id && r.invoiceId == null)
        .fold(0, (s, r) => s + r.amountPaise);
    final left = payment.amountPaise - applied - returned;
    return left < 0 ? 0 : left;
  }

  /// Successful advance money held for a ticket and not yet invoiced.
  int advanceCredit(String ticketId) => payments
      .where((p) => p.ticketId == ticketId && p.kind == PaymentKind.advance)
      .fold(0, (s, p) => s + unallocated(p));

  /// Payments that paid (part of) [invoice]: direct payments plus advances allocated to it.
  List<PaymentTransaction> paymentsFor(Invoice invoice) {
    final viaAllocation = allocations.where((a) => a.invoiceId == invoice.id).map((a) => a.paymentId).toSet();
    return payments.where((p) => p.invoiceId == invoice.id || viaAllocation.contains(p.id)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Total received across everything (successful payments minus refunds).
  int get totalReceived =>
      payments.where((p) => p.status.countsAsReceived).fold(0, (s, p) => s + p.amountPaise) -
      refunds.fold(0, (s, r) => s + r.amountPaise);
}
