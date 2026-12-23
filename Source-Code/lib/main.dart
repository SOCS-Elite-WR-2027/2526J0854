import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/auth_service.dart';
import 'services/firebase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final FirebaseOptions? options = FirebaseConfig.currentPlatformOptions;
  String? setupError;
  bool firebaseConfigured = false;

  if (options == null) {
    setupError = 'Firebase client configuration is missing for this platform.';
  } else {
    try {
      await Firebase.initializeApp(options: options);
      firebaseConfigured = true;
    } on FirebaseException catch (error) {
      setupError = error.message ?? 'Firebase initialization failed.';
    }
  }

  await AuthService.instance.configure(
    firebaseConfigured: firebaseConfigured,
    firebaseSetupError: setupError,
  );

  runApp(
    StockaApp(
      firebaseConfigured: firebaseConfigured,
      firebaseSetupError: setupError,
    ),
  );
}
