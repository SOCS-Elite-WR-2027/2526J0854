import 'package:material_ui/material_ui.dart';

import '../data/inventory_repository.dart';
import '../models/supply_item.dart';
import '../widgets/summary_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final InventoryRepository _inventoryRepository = InventoryRepository();

  @override
  void initState() {
    super.initState();
    _inventoryRepository.load();
  }

  @override
  void dispose() {
    _inventoryRepository.dispose();
    super.dispose();
  }

  bool _isExpiringSoon(SupplyItem item) {
    final DateTime? expiry = item.expiryDate;
    if (expiry == null) return false;

    final DateTime now = DateTime.now();
    return !expiry.isBefore(now) &&
        expiry.isBefore(now.add(const Duration(days: 30)));
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _inventoryRepository,
      builder: (BuildContext context, Widget? child) {
        final List<SupplyItem> items = _inventoryRepository.items;
        final int lowStockCount = items
            .where((SupplyItem item) => item.quantity <= item.lowStockThreshold)
            .length;
        final int expiringSoonCount = items.where(_isExpiringSoon).length;

        return Scaffold(
          appBar: AppBar(title: const Text('Stocka'), centerTitle: false),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  'Supply inventory overview',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Track essential supplies and stay ready before and during an incident.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                SummaryCard(label: 'Total items', value: '${items.length}'),
                const SizedBox(height: 12),
                SummaryCard(label: 'Low stock', value: '$lowStockCount'),
                const SizedBox(height: 12),
                SummaryCard(
                  label: 'Expiring soon',
                  value: '$expiringSoonCount',
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline, color: scheme.primary),
                    title: const Text('Inventory status'),
                    subtitle: const Text(
                      'Summary updates automatically as your supplies change.',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
