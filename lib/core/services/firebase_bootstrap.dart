import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';

bool _firebaseInitialized = false;

bool get isFirebaseInitialized => _firebaseInitialized;

/// Initializes Firebase for supported platforms (Android).
/// In widget tests or unsupported platforms (e.g. Web before Web app config),
/// safely leaves [_firebaseInitialized] as `false` so local/mock fallbacks work.
Future<bool> initializeFirebaseSafely() async {
  if (_firebaseInitialized) return true;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _firebaseInitialized = true;
  } catch (_) {
    _firebaseInitialized = false;
  }
  return _firebaseInitialized;
}

final firebaseReadyProvider = Provider<bool>((ref) => _firebaseInitialized);
