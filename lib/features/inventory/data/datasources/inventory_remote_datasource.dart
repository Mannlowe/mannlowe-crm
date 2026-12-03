import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/part_usage.dart';
import '../../domain/entities/spare_part.dart';
import '../models/inventory_json.dart';

class InventoryRemoteDataSource {
  InventoryRemoteDataSource(ApiClient api)
      : parts = RemoteCollection(api, 'parts', decode: SparePartJson.decode, encode: SparePartJson.encode),
        usages = RemoteCollection(api, 'part-usages', decode: PartUsageJson.decode, encode: PartUsageJson.encode);
  final RemoteCollection<SparePart> parts;
  final RemoteCollection<PartUsage> usages;
}
