import '../../../../shared/models/money.dart';

/// Every invoice belongs to a client and a ticket.
///
/// Total = labour + visit + parts + tax - discount. Outstanding is never
/// stored: it is derived from successful payment allocations
/// (see PaymentCalculator).
class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.ticketId,
    required this.orgId,
    required this.charges,
    required this.issuedAt,
    required this.dueAt,
    this.estimateId,
  });

  final String id;
  final String number; // INV-2026-0001
  final String ticketId;
  final String orgId;
  final ChargeBreakdown charges;
  final DateTime issuedAt;
  final DateTime dueAt;
  final String? estimateId;

  int get totalPaise => charges.totalPaise;
}
