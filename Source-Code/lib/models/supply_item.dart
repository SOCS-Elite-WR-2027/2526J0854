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
    this.imagePath,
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
  final String? imagePath;

  SupplyItem copyWith({
    String? id,
    String? name,
    String? category,
    int? quantity,
    String? unit,
    int? lowStockThreshold,
    String? location,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    String? notes,
    DateTime? updatedAt,
    String? imagePath,
    bool clearImagePath = false,
  }) {
    return SupplyItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      location: location ?? this.location,
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'lowStockThreshold': lowStockThreshold,
        'location': location,
        'expiryDate': expiryDate?.toIso8601String(),
        'notes': notes,
        'updatedAt': updatedAt.toIso8601String(),
        'imagePath': imagePath,
      };

  factory SupplyItem.fromJson(Map<String, dynamic> json) {
    return SupplyItem(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      quantity: json['quantity'] as int,
      unit: json['unit'] as String,
      lowStockThreshold: json['lowStockThreshold'] as int,
      location: json['location'] as String,
      expiryDate: json['expiryDate'] == null
          ? null
          : DateTime.tryParse(json['expiryDate'] as String),
      notes: json['notes'] as String? ?? '',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      imagePath: json['imagePath'] as String?,
    );
  }
}
