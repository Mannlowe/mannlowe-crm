/// Payment state used by transactions and (derived) by invoices.
enum PaymentStatus {
  paid('Paid'),
  partial('Partial'),
  pending('Pending'),
  failed('Failed'),
  refunded('Refunded');

  const PaymentStatus(this.label);
  final String label;

  /// Money actually reached us (a later refund is tracked separately).
  bool get countsAsReceived => this == paid || this == refunded;
}

/// Advance (before the invoice), partial instalment, or settling payment.
enum PaymentKind {
  advance('Advance'),
  partial('Partial'),
  full('Full');

  const PaymentKind(this.label);
  final String label;
}

/// Simulated methods. Nothing here ever reaches a real UPI/card network.
enum PaymentMethod {
  upi('UPI'),
  card('Card'),
  netBanking('Net banking'),
  bankTransfer('Bank transfer');

  const PaymentMethod(this.label);
  final String label;
}
