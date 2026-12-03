import '../../domain/entities/equipment_asset.dart';
import '../../domain/repositories/asset_repository.dart';
import '../datasources/asset_remote_datasource.dart';

class AssetRepositoryImpl implements AssetRepository {
  AssetRepositoryImpl(this._ds);
  final AssetRemoteDataSource _ds;

  @override
  Future<List<EquipmentAsset>> getAll({String? orgId}) =>
      _ds.assets.list(where: {'orgId': ?orgId});
  @override
  Future<EquipmentAsset> getById(String id) => _ds.assets.get(id);
}
