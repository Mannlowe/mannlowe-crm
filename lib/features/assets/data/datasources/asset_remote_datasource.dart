import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/equipment_asset.dart';
import '../models/equipment_asset_json.dart';

class AssetRemoteDataSource {
  AssetRemoteDataSource(ApiClient api)
      : assets = RemoteCollection(api, 'equipment', decode: EquipmentAssetJson.decode, encode: EquipmentAssetJson.encode);
  final RemoteCollection<EquipmentAsset> assets;
}
