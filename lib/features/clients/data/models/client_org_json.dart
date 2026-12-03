import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities/client_org.dart';

abstract final class ClientOrgJson {
  static ClientOrg decode(Json j) => ClientOrg(
        id: j['id'] as String,
        name: j['name'] as String,
        industry: j['industry'] as String,
        city: j['city'] as String,
        address: j['address'] as String,
        region: j['region'] as String,
        contactName: j['contactName'] as String,
        contactEmail: j['contactEmail'] as String,
        contactPhone: j['contactPhone'] as String,
        managerId: j['managerId'] as String?,
        active: (j['active'] as bool?) ?? true,
      );

  static Json encode(ClientOrg o) => {
        'id': o.id,
        'name': o.name,
        'industry': o.industry,
        'city': o.city,
        'address': o.address,
        'region': o.region,
        'contactName': o.contactName,
        'contactEmail': o.contactEmail,
        'contactPhone': o.contactPhone,
        'managerId': o.managerId,
        'active': o.active,
      };
}
