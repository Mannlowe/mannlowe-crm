class SparePart {
  const SparePart({
    required this.id,
    required this.sku,
    required this.name,
    required this.category,
    required this.unit,
    required this.stock,
    required this.reorderLevel,
    required this.unitPricePaise,
    required this.warehouse,
  });

  final String id;
  final String sku; // part number
  final String name;
  final String category;

  /// pcs, set, pair, m ...
  final String unit;
  final int stock;
  final int reorderLevel;
  final int unitPricePaise;
  final String warehouse;

  bool get lowStock => stock <= reorderLevel;
  bool get outOfStock => stock <= 0;

  SparePart copyWith({int? stock, int? reorderLevel, int? unitPricePaise}) => SparePart(
        id: id,
        sku: sku,
        name: name,
        category: category,
        unit: unit,
        stock: stock ?? this.stock,
        reorderLevel: reorderLevel ?? this.reorderLevel,
        unitPricePaise: unitPricePaise ?? this.unitPricePaise,
        warehouse: warehouse,
      );
}
