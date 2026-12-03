import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities/part_usage.dart';
import '../../domain/entities/spare_part.dart';

abstract final class SparePartJson {
  static SparePart decode(Json j) => SparePart(
        id: j['id'] as String,
        sku: j['sku'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        unit: (j['unit'] as String?) ?? 'pcs',
        stock: j['stock'] as int,
        reorderLevel: j['reorderLevel'] as int,
        unitPricePaise: j['unitPricePaise'] as int,
        warehouse: j['warehouse'] as String,
      );

  static Json encode(SparePart p) => {
        'id': p.id,
        'sku': p.sku,
        'name': p.name,
        'category': p.category,
        'unit': p.unit,
        'stock': p.stock,
        'reorderLevel': p.reorderLevel,
        'unitPricePaise': p.unitPricePaise,
        'warehouse': p.warehouse,
      };
}

abstract final class PartUsageJson {
  static PartUsage decode(Json j) => PartUsage(
        id: j['id'] as String,
        ticketId: j['ticketId'] as String,
        partId: j['partId'] as String,
        quantity: j['quantity'] as int,
        unit: (j['unit'] as String?) ?? 'pcs',
        unitPricePaise: j['unitPricePaise'] as int,
        addedBy: j['addedBy'] as String,
        at: dateOf(j['at']),
        remarks: (j['remarks'] as String?) ?? '',
      );

  static Json encode(PartUsage u) => {
        'id': u.id,
        'ticketId': u.ticketId,
        'partId': u.partId,
        'quantity': u.quantity,
        'unit': u.unit,
        'unitPricePaise': u.unitPricePaise,
        'addedBy': u.addedBy,
        'at': u.at.toIso8601String(),
        'remarks': u.remarks,
      };
}
