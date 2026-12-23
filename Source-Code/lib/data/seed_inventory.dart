import '../models/supply_item.dart';

List<SupplyItem> seedInventory() {
  final DateTime now = DateTime.now();
  return <SupplyItem>[
    SupplyItem(
      id: 'water',
      name: 'Drinking Water',
      category: 'Water',
      quantity: 24,
      unit: 'bottles',
      lowStockThreshold: 12,
      location: 'Kitchen cupboard',
      expiryDate: now.add(const Duration(days: 180)),
      notes: 'Keep in a cool, dry place.',
      updatedAt: now,
    ),
    SupplyItem(
      id: 'first-aid',
      name: 'First Aid Kit',
      category: 'Medical',
      quantity: 3,
      unit: 'kits',
      lowStockThreshold: 2,
      location: 'Hall cabinet',
      expiryDate: now.add(const Duration(days: 320)),
      notes: 'Check dressing and medicine expiry dates.',
      updatedAt: now,
    ),
    SupplyItem(
      id: 'batteries',
      name: 'AA Batteries',
      category: 'Power',
      quantity: 8,
      unit: 'packs',
      lowStockThreshold: 10,
      location: 'Utility drawer',
      notes: 'Store away from heat.',
      updatedAt: now,
    ),
  ];
}
