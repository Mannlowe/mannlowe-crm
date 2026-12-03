/// A refund is always traceable to the original payment (and the invoice it
/// was allocated to, when any).
class Refund {
  const Refund({
    required this.id,
    required this.paymentId,
    required this.amountPaise,
    required this.reason,
    required this.issuedBy,
    required this.createdAt,
    required this.reference,
    this.invoiceId,
  });

  final String id;
  final String paymentId;
  final String? invoiceId;
  final int amountPaise;
  final String reason;
  final String issuedBy;
  final DateTime createdAt;
  final String reference; // DEMO-RFND-xxxx
}
