import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onSignOut,
  });

  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeModeChanged;
  final Future<void> Function() onSignOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _nameKey = 'stocka_profile_name';
  static const String _lowStockNotificationsKey =
      'stocka_low_stock_notifications';
  static const String _expiryNotificationsKey = 'stocka_expiry_notifications';

  SharedPreferences? _preferences;
  String _name = 'Stocka user';
  String _email = '';
  bool _lowStockNotifications = true;
  bool _expiryNotifications = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<SharedPreferences> _getPreferences() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<void> _loadSettings() async {
    final SharedPreferences preferences = await _getPreferences();
    if (!mounted) return;
    final AuthUser? user = AuthService.instance.currentUser;
    setState(() {
      _name =
          user?.displayName ?? preferences.getString(_nameKey) ?? 'Stocka user';
      _email = user?.email ?? '';
      _lowStockNotifications =
          preferences.getBool(_lowStockNotificationsKey) ?? true;
      _expiryNotifications =
          preferences.getBool(_expiryNotificationsKey) ?? true;
    });
  }

  Future<void> _editProfile() async {
    final TextEditingController nameController = TextEditingController(
      text: _name,
    );

    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, nameController.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    nameController.dispose();
    if (name == null) return;

    final String updatedName = name.isEmpty ? 'Stocka user' : name;
    if (AuthService.instance.currentUser != null) {
      await AuthService.instance.updateDisplayName(updatedName);
    }
    setState(() {
      _name = updatedName;
    });

    final SharedPreferences preferences = await _getPreferences();
    if (!await preferences.setString(_nameKey, updatedName)) {
      _showSaveError();
    }
  }

  Future<void> _setLowStockNotifications(bool enabled) async {
    setState(() {
      _lowStockNotifications = enabled;
    });
    final SharedPreferences preferences = await _getPreferences();
    if (!await preferences.setBool(_lowStockNotificationsKey, enabled)) {
      _showSaveError();
    }
  }

  Future<void> _setExpiryNotifications(bool enabled) async {
    setState(() {
      _expiryNotifications = enabled;
    });
    final SharedPreferences preferences = await _getPreferences();
    if (!await preferences.setBool(_expiryNotificationsKey, enabled)) {
      _showSaveError();
    }
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    await widget.onThemeModeChanged(themeMode);
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not save your settings.')),
    );
  }

  Future<void> _changePassword() async {
    final String? email = AuthService.instance.currentUser?.email;
    if (email == null) {
      _showMessage('No email address is associated with this account.');
      return;
    }
    final bool? shouldSend = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Text('Send a secure password reset link to $email?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    if (shouldSend != true) return;

    try {
      await AuthService.instance.sendPasswordReset(email);
      if (mounted) {
        _showMessage(
          'If this account is eligible, a reset link has been sent.',
        );
      }
    } on AuthFailure catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _confirmSignOut() async {
    final bool? shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again to access Stocka.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (shouldSignOut != true) return;

    try {
      await widget.onSignOut();
    } catch (_) {
      if (mounted) _showMessage('Could not sign out. Please try again.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Text('Your account', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.person_outline),
                ),
                title: Text(_name),
                subtitle: Text(_email.isEmpty ? 'No email added' : _email),
                trailing: IconButton(
                  tooltip: 'Edit profile',
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              child: RadioGroup<ThemeMode>(
                groupValue: widget.themeMode,
                onChanged: (ThemeMode? mode) {
                  if (mode != null) _setThemeMode(mode);
                },
                child: const Column(
                  children: <Widget>[
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.system,
                      title: Text('System default'),
                      secondary: Icon(Icons.brightness_auto_outlined),
                    ),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.light,
                      title: Text('Light'),
                      secondary: Icon(Icons.light_mode_outlined),
                    ),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.dark,
                      title: Text('Dark'),
                      secondary: Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Notifications',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  SwitchListTile(
                    value: _lowStockNotifications,
                    onChanged: _setLowStockNotifications,
                    title: const Text('Low-stock reminders'),
                    subtitle: const Text('When a supply reaches its threshold'),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: _expiryNotifications,
                    onChanged: _setExpiryNotifications,
                    title: const Text('Expiry reminders'),
                    subtitle: const Text(
                      'For supplies nearing their expiry date',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                'Preferences are saved on this device. Notification delivery is not configured in this build.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Account security',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.password_outlined),
                    title: const Text('Change password'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _changePassword,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.logout, color: colors.error),
                    title: Text(
                      'Sign out',
                      style: TextStyle(color: colors.error),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _confirmSignOut,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('About Stocka', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  const ListTile(
                    leading: Icon(Icons.inventory_2_outlined),
                    title: Text('Stocka'),
                    subtitle: Text('Emergency supply management'),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Version'),
                    subtitle: Text('1.0.0'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone_android_outlined),
                    title: const Text('Your data'),
                    subtitle: Text(
                      AuthService.instance.usesFirebase
                          ? 'Account access is managed by Firebase. Inventory and preferences are stored locally on this device.'
                          : 'Accounts, inventory and preferences are stored locally on this device.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
