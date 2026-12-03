import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/entities/sla_policy.dart';
import '../models/settings_json.dart';

class SettingsRemoteDataSource {
  SettingsRemoteDataSource(this.api)
      : categories = RemoteCollection(api, 'categories', decode: ServiceCategoryJson.decode, encode: ServiceCategoryJson.encode),
        slaPolicies = RemoteCollection(
          api,
          'sla-policies',
          idField: 'priority',
          decode: SlaPolicyJson.decode,
          encode: SlaPolicyJson.encode,
        );
  final ApiClient api;
  final RemoteCollection<ServiceCategory> categories;
  final RemoteCollection<SlaPolicy> slaPolicies;
}
