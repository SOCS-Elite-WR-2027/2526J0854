import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/inventory_repository.dart';
import '../models/supply_item.dart';

final InventoryRepository inventoryRepository = InventoryRepository();

enum _StockFilter { all, healthy, low, expiring, expired }

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  _StockFilter _filter = _StockFilter.all;

  @override
  void initState() {
    super.initState();
    inventoryRepository.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isExpired(SupplyItem item) =>
      item.expiryDate != null && item.expiryDate!.isBefore(DateTime.now());

  bool _isExpiring(SupplyItem item) {
    final DateTime? expiry = item.expiryDate;
    if (expiry == null) return false;
    final DateTime now = DateTime.now();
    return !expiry.isBefore(now) &&
        expiry.isBefore(now.add(const Duration(days: 30)));
  }

  bool _isLow(SupplyItem item) => item.quantity <= item.lowStockThreshold;

  String _status(SupplyItem item) {
    if (_isExpired(item)) return 'Expired';
    if (_isExpiring(item)) return 'Expiring';
    if (_isLow(item)) return 'Low stock';
    return 'Healthy';
  }

  Color _statusColor(BuildContext context, SupplyItem item) {
    if (_isExpired(item)) return Colors.red;
    if (_isExpiring(item)) return Colors.orange;
    if (_isLow(item)) return Colors.amber.shade800;
    return Theme.of(context).colorScheme.primary;
  }

  List<SupplyItem> get _filteredItems {
    final String query = _searchController.text.trim().toLowerCase();
    return inventoryRepository.items.where((SupplyItem item) {
      final bool matchesSearch = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.location.toLowerCase().contains(query);
      final bool matchesFilter = switch (_filter) {
        _StockFilter.all => true,
        _StockFilter.healthy => !_isExpired(item) &&
            !_isExpiring(item) &&
            !_isLow(item),
        _StockFilter.low => _isLow(item),
        _StockFilter.expiring => _isExpiring(item),
        _StockFilter.expired => _isExpired(item),
      };
      return matchesSearch && matchesFilter;
    }).toList();
  }

  Future<void> _openEditor({SupplyItem? item}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => _SupplyEditor(
        item: item,
        onSave: (SupplyItem saved) async {
          if (item == null) {
            await inventoryRepository.add(saved);
          } else {
            await inventoryRepository.update(saved);
          }
          if (!context.mounted) return;
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _confirmDelete(SupplyItem item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete supply'),
        content: Text('Remove "${item.name}" from inventory?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await inventoryRepository.delete(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name} deleted')),
        );
      }
    }
  }

  Future<void> _changeQuantity(SupplyItem item, int delta) async {
    final int nextQuantity = (item.quantity + delta).clamp(0, 999999);
    await inventoryRepository.update(
      item.copyWith(
        quantity: nextQuantity,
        expiryDate: item.expiryDate,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: inventoryRepository,
      builder: (BuildContext context, Widget? child) {
        final List<SupplyItem> items = _filteredItems;
        final int lowCount =
            inventoryRepository.items.where(_isLow).length;
        final int expiryCount = inventoryRepository.items
            .where((SupplyItem item) => _isExpiring(item) || _isExpired(item))
            .length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Emergency Supplies'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Add supply',
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
            label: const Text('Add supply'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search supplies',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.clear),
                                ),
                          filled: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      _filterChip('All', _StockFilter.all),
                      _filterChip('Healthy', _StockFilter.healthy),
                      _filterChip('Low', _StockFilter.low),
                      _filterChip('Expiring', _StockFilter.expiring),
                      _filterChip('Expired', _StockFilter.expired),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _summaryChip(
                      '${inventoryRepository.items.length} items',
                      Icons.inventory_2_outlined,
                      Theme.of(context).colorScheme.primaryContainer,
                    ),
                    _summaryChip(
                      '$lowCount low',
                      Icons.warning_amber_outlined,
                      Colors.amber.shade100,
                    ),
                    _summaryChip(
                      '$expiryCount expiry',
                      Icons.event_outlined,
                      Colors.orange.shade100,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!inventoryRepository.isLoaded)
                  const Center(child: CircularProgressIndicator())
                else if (items.isEmpty)
                  _emptyState(context)
                else
                  ...items.map(
                    (SupplyItem item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _supplyCard(item),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filterChip(String label, _StockFilter value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _filter == value,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  Widget _summaryChip(String label, IconData icon, Color color) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      backgroundColor: color,
      side: BorderSide.none,
    );
  }

  Widget _emptyState(BuildContext context) {
    final bool hasFilters = _searchController.text.isNotEmpty ||
        _filter != _StockFilter.all;
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: <Widget>[
          Icon(
            hasFilters ? Icons.search_off : Icons.inventory_2_outlined,
            size: 56,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(
            hasFilters ? 'No matching supplies' : 'No supplies yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? 'Try another search or filter.'
                : 'Add an emergency supply to start tracking stock.',
          ),
        ],
      ),
    );
  }

  Widget _supplyCard(SupplyItem item) {
    final Color statusColor = _statusColor(context, item);
    final String expiryText = item.expiryDate == null
        ? 'No expiry date'
        : 'Expires ${_formatDate(item.expiryDate!)}';
    final bool hasImage =
        item.imagePath != null && File(item.imagePath!).existsSync();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 48,
                height: 48,
                color: statusColor.withValues(alpha: 0.14),
                child: hasImage
                    ? Image.file(
                        File(item.imagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.inventory_2_outlined,
                          color: statusColor,
                        ),
                      )
                    : Icon(Icons.inventory_2_outlined, color: statusColor),
              ),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('${item.category} • ${item.location.isEmpty ? 'No location' : item.location}'),
            trailing: PopupMenuButton<String>(
              onSelected: (String value) {
                if (value == 'edit') _openEditor(item: item);
                if (value == 'delete') _confirmDelete(item);
              },
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _status(item),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      expiryText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    IconButton.filledTonal(
                      tooltip: 'Decrease quantity',
                      onPressed: item.quantity == 0
                          ? null
                          : () => _changeQuantity(item, -1),
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Text(
                            '${item.quantity}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            item.unit,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton.filled(
                      tooltip: 'Increase quantity',
                      onPressed: () => _changeQuantity(item, 1),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Minimum stock: ${item.lowStockThreshold} ${item.unit}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

class _SupplyEditor extends StatefulWidget {
  const _SupplyEditor({required this.onSave, this.item});

  final SupplyItem? item;
  final Future<void> Function(SupplyItem item) onSave;

  @override
  State<_SupplyEditor> createState() => _SupplyEditorState();
}

class _SupplyEditorState extends State<_SupplyEditor> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _minimum;
  late final TextEditingController _location;
  late final TextEditingController _notes;
  String _category = 'Medical';
  String _unit = 'items';
  DateTime? _expiryDate;
  String? _imagePath;
  bool _saving = false;
  final ImagePicker _imagePicker = ImagePicker();

  static const List<String> _categories = <String>[
    'Medical',
    'Water',
    'Food',
    'Power',
    'Shelter',
    'Communication',
    'Tools',
    'Other',
  ];

  static const List<String> _units = <String>[
    'items',
    'kits',
    'bottles',
    'packs',
    'boxes',
    'liters',
    'kg',
  ];

  @override
  void initState() {
    super.initState();
    final SupplyItem? item = widget.item;
    _name = TextEditingController(text: item?.name);
    _quantity = TextEditingController(text: item?.quantity.toString() ?? '0');
    _minimum =
        TextEditingController(text: item?.lowStockThreshold.toString() ?? '0');
    _location = TextEditingController(text: item?.location);
    _notes = TextEditingController(text: item?.notes);
    if (item != null) {
      _category =
          _categories.contains(item.category) ? item.category : 'Other';
      _unit = _units.contains(item.unit) ? item.unit : 'items';
      _expiryDate = item.expiryDate;
      _imagePath = item.imagePath;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _minimum.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? now,
      firstDate: now.subtract(const Duration(days: 3650)),
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _pickImage() async {
    final XFile? picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null || !mounted) return;
    setState(() => _imagePath = picked.path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final SupplyItem item = SupplyItem(
      id: widget.item?.id ??
          'supply-${DateTime.now().microsecondsSinceEpoch}',
      name: _name.text.trim(),
      category: _category,
      quantity: int.parse(_quantity.text.trim()),
      unit: _unit,
      lowStockThreshold: int.parse(_minimum.text.trim()),
      location: _location.text.trim(),
      expiryDate: _expiryDate,
      notes: _notes.text.trim(),
      updatedAt: DateTime.now(),
      imagePath: _imagePath,
    );
    await widget.onSave(item);
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets viewInsets = MediaQuery.viewInsetsOf(context);
    return Padding(
      padding: viewInsets,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (BuildContext context, ScrollController controller) {
          return Form(
            key: _formKey,
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.item == null ? 'Add emergency supply' : 'Edit supply',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (String? value) =>
                      value == null || value.trim().isEmpty
                          ? 'Enter an item name'
                          : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: _categories
                      .map((String value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ))
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _quantity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          border: OutlineInputBorder(),
                        ),
                        validator: _nonNegativeInteger,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _unit,
                        decoration: const InputDecoration(
                          labelText: 'Unit',
                          border: OutlineInputBorder(),
                        ),
                        items: _units
                            .map((String value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ))
                            .toList(),
                        onChanged: (String? value) {
                          if (value != null) setState(() => _unit = value);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _minimum,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Minimum stock level',
                    border: OutlineInputBorder(),
                  ),
                  validator: _nonNegativeInteger,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(
                    labelText: 'Storage location',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Photo', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 88,
                        height: 88,
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        child: _imagePath != null && File(_imagePath!).existsSync()
                            ? Image.file(
                                File(_imagePath!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
                              )
                            : const Icon(Icons.add_a_photo_outlined),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(_imagePath == null ? 'Add photo' : 'Change photo'),
                          ),
                          if (_imagePath != null)
                            TextButton(
                              onPressed: () => setState(() => _imagePath = null),
                              child: const Text('Remove'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickExpiry,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    _expiryDate == null
                        ? 'Set expiry date'
                        : 'Expires ${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                  ),
                ),
                if (_expiryDate != null)
                  TextButton(
                    onPressed: () => setState(() => _expiryDate = null),
                    child: const Text('Clear expiry date'),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(widget.item == null ? 'Add supply' : 'Save changes'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _nonNegativeInteger(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a number';
    final int? number = int.tryParse(value.trim());
    if (number == null || number < 0) return 'Enter zero or more';
    return null;
  }
}
