/// Money is always integer paise (1 INR = 100 paise). No floating point
/// arithmetic is ever used for amounts.
extension type const Paise(int value) {
  const Paise.zero() : value = 0;

  /// Whole rupees -> paise.
  factory Paise.rupees(int rupees) => Paise(rupees * 100);

  Paise operator +(Paise other) => Paise(value + other.value);
  Paise operator -(Paise other) => Paise(value - other.value);
  bool get isZero => value == 0;
}

/// Basis-point percentage helper: 1800 bps = 18%. Rounds half up in paise.
int applyBasisPoints(int paise, int basisPoints) => ((paise * basisPoints) + 5000) ~/ 10000;

/// Charge lines shared by estimates and invoices.
///
///   total = labour + visit + parts + additional + tax - discount
///
/// "additional" is for extra approved charges on a quotation; it is zero on
/// ordinary invoices, where the formula reads exactly
/// Labour + Visit Charges + Parts + Tax - Discount.
class ChargeBreakdown {
  const ChargeBreakdown({
    this.labourPaise = 0,
    this.visitChargePaise = 0,
    this.partsPaise = 0,
    this.additionalPaise = 0,
    this.taxPaise = 0,
    this.discountPaise = 0,
  });

  final int labourPaise;
  final int visitChargePaise;
  final int partsPaise;
  final int additionalPaise;
  final int taxPaise;
  final int discountPaise;

  int get subtotalPaise => labourPaise + visitChargePaise + partsPaise + additionalPaise;
  int get totalPaise => subtotalPaise + taxPaise - discountPaise;

  /// Builds a breakdown and derives tax from [taxBasisPoints] applied to the
  /// taxable amount (subtotal - discount).
  factory ChargeBreakdown.withTax({
    required int labourPaise,
    required int visitChargePaise,
    required int partsPaise,
    int additionalPaise = 0,
    int discountPaise = 0,
    required int taxBasisPoints,
  }) {
    final taxable = labourPaise + visitChargePaise + partsPaise + additionalPaise - discountPaise;
    return ChargeBreakdown(
      labourPaise: labourPaise,
      visitChargePaise: visitChargePaise,
      partsPaise: partsPaise,
      additionalPaise: additionalPaise,
      discountPaise: discountPaise,
      taxPaise: applyBasisPoints(taxable < 0 ? 0 : taxable, taxBasisPoints),
    );
  }
}
