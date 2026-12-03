/// A spare consumed on a ticket. Price is captured at time of use.
class PartUsage {
  const PartUsage({
    required this.id,
    required this.ticketId,
    required this.partId,
    required this.quantity,
    required this.unit,
    required this.unitPricePaise,
    required this.addedBy,
    required this.at,
    this.remarks = '',
  });

  final String id;
  final String ticketId;
  final String partId;
  final int quantity;
  final String unit;
  final int unitPricePaise;
  final String addedBy;
  final DateTime at;
  final String remarks;

  int get totalPaise => quantity * unitPricePaise;
}
