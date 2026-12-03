import '../../../../shared/enums/payment_enums.dart';

/// A simulated transaction. Always DEMO - no gateway is ever contacted.
///
/// A payment is made for a ticket and either targets an invoice directly
/// ([invoiceId]) or is an advance ([kind] == advance, no invoice yet). Money
/// is applied to invoices through [PaymentAllocation] records, and returned
/// through [Refund] records that point back at the payment.
class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.orgId,
    required this.ticketId,
    required this.amountPaise,
    required this.method,
    required this.status,
    required this.kind,
    required this.createdAt,
    required this.reference,
    required this.payerId,
    this.invoiceId,
    this.failureReason,
  });

  final String id;
  final String orgId;
  final String ticketId;
  final String? invoiceId;
  final int amountPaise; // always positive
  final PaymentMethod method;
  final PaymentStatus status;
  final PaymentKind kind;
  final DateTime createdAt;
  final String reference; // DEMO-TXN-xxxx
  final String payerId;
  final String? failureReason;

  bool get isDemo => reference.startsWith('DEMO');

  PaymentTransaction copyWith({PaymentStatus? status, String? failureReason, String? invoiceId}) => PaymentTransaction(
        id: id,
        orgId: orgId,
        ticketId: ticketId,
        invoiceId: invoiceId ?? this.invoiceId,
        amountPaise: amountPaise,
        method: method,
        status: status ?? this.status,
        kind: kind,
        createdAt: createdAt,
        reference: reference,
        payerId: payerId,
        failureReason: failureReason ?? this.failureReason,
      );
}
