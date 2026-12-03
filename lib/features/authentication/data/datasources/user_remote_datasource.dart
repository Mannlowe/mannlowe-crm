import '../../../../core/network/api_client.dart';
import '../../../../core/network/remote_collection.dart';
import '../../domain/entities/app_user.dart';
import '../models/app_user_json.dart';

class UserRemoteDataSource {
  UserRemoteDataSource(ApiClient api)
      : users = RemoteCollection(api, 'users', decode: AppUserJson.decode, encode: AppUserJson.encode);
  final RemoteCollection<AppUser> users;
}
