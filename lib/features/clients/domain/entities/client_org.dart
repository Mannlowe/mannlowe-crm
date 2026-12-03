class ClientOrg {
  const ClientOrg({
    required this.id,
    required this.name,
    required this.industry,
    required this.city,
    required this.address,
    required this.region,
    required this.contactName,
    required this.contactEmail,
    required this.contactPhone,
    this.managerId,
    this.active = true,
  });

  final String id;
  final String name;
  final String industry;
  final String city;
  final String address;

  /// West / South / North / East - used for ticket region filters.
  final String region;
  final String contactName;
  final String contactEmail;
  final String contactPhone;

  /// Operations manager responsible for this client (manager data scope).
  final String? managerId;
  final bool active;

  ClientOrg copyWith({String? name, String? industry, String? city, String? address, String? managerId, bool? active}) =>
      ClientOrg(
        id: id,
        name: name ?? this.name,
        industry: industry ?? this.industry,
        city: city ?? this.city,
        address: address ?? this.address,
        region: region,
        contactName: contactName,
        contactEmail: contactEmail,
        contactPhone: contactPhone,
        managerId: managerId ?? this.managerId,
        active: active ?? this.active,
      );
}
