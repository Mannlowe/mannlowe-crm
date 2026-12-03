import '../entities/equipment_asset.dart';

abstract interface class AssetRepository {
  Future<List<EquipmentAsset>> getAll({String? orgId});
  Future<EquipmentAsset> getById(String id);
}
