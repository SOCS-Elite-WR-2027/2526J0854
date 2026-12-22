import 'package:material_ui/material_ui.dart';

import '../widgets/summary_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stocka'),
        centerTitle: false,
      ),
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
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            const SummaryCard(label: 'Total items', value: '0'),
            const SizedBox(height: 12),
            const SummaryCard(label: 'Low stock', value: '0'),
            const SizedBox(height: 12),
            const SummaryCard(label: 'Expiring soon', value: '0'),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: Icon(Icons.info_outline, color: scheme.primary),
                title: const Text('Getting started'),
                subtitle: const Text(
                  'Add your first supply record to see a live status summary here.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
