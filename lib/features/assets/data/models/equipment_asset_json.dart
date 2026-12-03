import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities/equipment_asset.dart';

abstract final class EquipmentAssetJson {
  static EquipmentAsset decode(Json j) => EquipmentAsset(
        id: j['id'] as String,
        orgId: j['orgId'] as String,
        name: j['name'] as String,
        model: j['model'] as String,
        serialNumber: j['serialNumber'] as String,
        site: j['site'] as String,
        address: j['address'] as String,
        region: j['region'] as String,
        capacityKw: (j['capacityKw'] as num).toDouble(),
        installedOn: dateOf(j['installedOn']),
        warrantyUntil: dateOf(j['warrantyUntil']),
      );

  static Json encode(EquipmentAsset a) => {
        'id': a.id,
        'orgId': a.orgId,
        'name': a.name,
        'model': a.model,
        'serialNumber': a.serialNumber,
        'site': a.site,
        'address': a.address,
        'region': a.region,
        'capacityKw': a.capacityKw,
        'installedOn': a.installedOn.toIso8601String(),
        'warrantyUntil': a.warrantyUntil.toIso8601String(),
      };
}
