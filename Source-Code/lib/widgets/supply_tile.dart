import 'package:material_ui/material_ui.dart';

class SupplyTile extends StatelessWidget {
  const SupplyTile({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}
