import '../../core/utils/json_helpers.dart';
import 'money.dart';

abstract final class ChargeJson {
  static ChargeBreakdown decode(Json j) => ChargeBreakdown(
        labourPaise: j['labourPaise'] as int,
        visitChargePaise: j['visitChargePaise'] as int,
        partsPaise: j['partsPaise'] as int,
        additionalPaise: (j['additionalPaise'] as int?) ?? 0,
        taxPaise: j['taxPaise'] as int,
        discountPaise: j['discountPaise'] as int,
      );

  static Json encode(ChargeBreakdown c) => {
        'labourPaise': c.labourPaise,
        'visitChargePaise': c.visitChargePaise,
        'partsPaise': c.partsPaise,
        'additionalPaise': c.additionalPaise,
        'taxPaise': c.taxPaise,
        'discountPaise': c.discountPaise,
        'totalPaise': c.totalPaise, // convenience for API consumers; ignored on decode
      };
}
