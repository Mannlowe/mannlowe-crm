/// Applies (part of) a successful payment to an invoice.
/// Outstanding = invoice total - successful payment allocations.
class PaymentAllocation {
  const PaymentAllocation({
    required this.id,
    required this.paymentId,
    required this.invoiceId,
    required this.amountPaise,
    required this.at,
  });

  final String id;
  final String paymentId;
  final String invoiceId;
  final int amountPaise;
  final DateTime at;
}
