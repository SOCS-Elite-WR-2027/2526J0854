import 'package:shared_preferences/shared_preferences.dart';

class InventoryStore {
  const InventoryStore();

  Future<String?> read() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('stocka_inventory');
  }

  Future<void> write(String value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('stocka_inventory', value);
  }
}
