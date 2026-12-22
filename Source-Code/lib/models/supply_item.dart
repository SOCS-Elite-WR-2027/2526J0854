class SupplyItem {
  const SupplyItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.lowStockThreshold,
    required this.location,
    required this.updatedAt,
    this.expiryDate,
    this.notes = '',
  });

  final String id;
  final String name;
  final String category;
  final int quantity;
  final String unit;
  final int lowStockThreshold;
  final String location;
  final DateTime? expiryDate;
  final String notes;
  final DateTime updatedAt;
}
