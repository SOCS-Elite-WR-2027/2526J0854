import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/auth_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

class StockaApp extends StatefulWidget {
  const StockaApp({
    super.key,
    required this.firebaseConfigured,
    this.firebaseSetupError,
  });

  final bool firebaseConfigured;
  final String? firebaseSetupError;

  @override
  State<StockaApp> createState() => _StockaAppState();
}

class _StockaAppState extends State<StockaApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
    AuthService.instance.configure(
      firebaseConfigured: widget.firebaseConfigured,
      firebaseSetupError: widget.firebaseSetupError,
    );
  }

  Future<void> _loadThemeMode() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? savedMode = preferences.getString('stocka_theme_mode');
    final ThemeMode themeMode = switch (savedMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    if (!mounted) return;
    setState(() {
      _themeMode = themeMode;
    });
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString('stocka_theme_mode', themeMode.name);
    if (!mounted) return;
    setState(() {
      _themeMode = themeMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stocka',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: AuthGate(
        firebaseConfigured: widget.firebaseConfigured,
        setupError: widget.firebaseSetupError,
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
      ),
    );
  }
}
