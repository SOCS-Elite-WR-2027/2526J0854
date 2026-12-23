import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../models/supply_item.dart';
import 'inventory_store.dart';
import 'seed_inventory.dart';

class InventoryRepository extends ChangeNotifier {
  InventoryRepository({InventoryStore? store})
      : _store = store ?? const InventoryStore();

  final InventoryStore _store;
  final List<SupplyItem> _items = <SupplyItem>[];
  bool _loaded = false;

  List<SupplyItem> get items => List<SupplyItem>.unmodifiable(_items);
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final String? raw = await _store.read();
    if (raw == null || raw.isEmpty) {
      _items
        ..clear()
        ..addAll(seedInventory());
    } else {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      _items
        ..clear()
        ..addAll(decoded.map(
          (dynamic item) =>
              SupplyItem.fromJson(item as Map<String, dynamic>),
        ));
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> add(SupplyItem item) async {
    _items.add(item);
    await _persist();
    notifyListeners();
  }

  Future<void> update(SupplyItem item) async {
    final index = _items.indexWhere((e) => e.id == item.id);
    if (index == -1) return;
    _items[index] = item;
    await _persist();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> reset() async {
    _items
      ..clear()
      ..addAll(seedInventory());
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final String encoded =
        jsonEncode(_items.map((SupplyItem item) => item.toJson()).toList());
    await _store.write(encoded);
  }
}
