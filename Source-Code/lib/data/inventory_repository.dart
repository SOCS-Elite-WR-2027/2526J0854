import '../models/supply_item.dart';

class InventoryRepository {
  InventoryRepository();

  final List<SupplyItem> _items = <SupplyItem>[];

  List<SupplyItem> get items => List<SupplyItem>.unmodifiable(_items);

  Future<void> load() async {}

  Future<void> add(SupplyItem item) async {
    _items.add(item);
  }

  Future<void> update(SupplyItem item) async {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index != -1) _items[index] = item;
  }

  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
  }
}
