/// A piece of installed FIMER equipment at a client site (product + service address).
class EquipmentAsset {
  const EquipmentAsset({
    required this.id,
    required this.orgId,
    required this.name,
    required this.model,
    required this.serialNumber,
    required this.site,
    required this.address,
    required this.region,
    required this.capacityKw,
    required this.installedOn,
    required this.warrantyUntil,
  });

  final String id;
  final String orgId;
  final String name;
  final String model;
  final String serialNumber;
  final String site;

  /// Service address shown on tickets.
  final String address;
  final String region;
  final double capacityKw;
  final DateTime installedOn;
  final DateTime warrantyUntil;

  bool underWarranty(DateTime now) => warrantyUntil.isAfter(now);
}
