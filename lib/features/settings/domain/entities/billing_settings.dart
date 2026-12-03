/// Tax and billing configuration. Rates are basis points (1800 = 18%).
class BillingSettings {
  const BillingSettings({
    this.gstBasisPoints = 1800,
    this.labourRatePerHourPaise = 150000,
    this.visitChargePaise = 50000,
    this.currency = 'INR',
    this.invoicePrefix = 'INV',
    this.paymentTermsDays = 15,
  });

  final int gstBasisPoints;
  final int labourRatePerHourPaise;
  final int visitChargePaise;
  final String currency;
  final String invoicePrefix;
  final int paymentTermsDays;

  BillingSettings copyWith({
    int? gstBasisPoints,
    int? labourRatePerHourPaise,
    int? visitChargePaise,
    int? paymentTermsDays,
  }) =>
      BillingSettings(
        gstBasisPoints: gstBasisPoints ?? this.gstBasisPoints,
        labourRatePerHourPaise: labourRatePerHourPaise ?? this.labourRatePerHourPaise,
        visitChargePaise: visitChargePaise ?? this.visitChargePaise,
        currency: currency,
        invoicePrefix: invoicePrefix,
        paymentTermsDays: paymentTermsDays ?? this.paymentTermsDays,
      );
}
