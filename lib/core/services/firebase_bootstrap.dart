import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import 'runtime_env.dart';

// NEW UPDATE (Mini Phase 3.1 - Safe Firebase Initialization with Test/Offline Fallback)
class FirebaseBootstrap {
  static bool _initialized = false;
  static String? _lastError;

  static bool get isReady => _initialized;
  static String? get lastError => _lastError;

  /// Initializes Firebase once on live targets.
  /// Returns `true` if Firebase is active, `false` in `flutter test` or if initialization fails.
  static Future<bool> initialize() async {
    if (isFlutterTest) {
      _initialized = false;
      return false;
    }
    if (Firebase.apps.isNotEmpty) {
      _initialized = true;
      _lastError = null;
      return true;
    }
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      _lastError = null;
      return true;
    } catch (e) {
      _initialized = false;
      _lastError = e.toString();
      return false;
    }
  }
}
