class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    this.active = true,
  });

  final String id;
  final String name;
  final String iconKey;
  final bool active;

  ServiceCategory copyWith({String? name, bool? active}) =>
      ServiceCategory(id: id, name: name ?? this.name, iconKey: iconKey, active: active ?? this.active);
}
