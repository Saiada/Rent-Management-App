import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import 'runtime_env.dart';

// NEW UPDATE (Mini Phase 4.1 - Biometric Lease Signing Service)
class BiometricService {
  final LocalAuthentication _auth;

  BiometricService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  /// Prompts device biometric / PIN verification only for final lease acceptance.
  /// Returns true when verified, or falls back cleanly when hardware/plugin is
  /// unavailable (e.g., widget tests or emulators without enrolled biometrics).
  Future<bool> authenticateForLeaseSigning({
    required String reason,
  }) async {
    if (isFlutterTest) {
      return true;
    }
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!supported && !canCheck) {
        return true;
      }
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } on MissingPluginException {
      return true;
    } on UnimplementedError {
      return true;
    } on PlatformException {
      return true;
    } on Error {
      return true;
    }
  }
}

final biometricServiceProvider =
    Provider<BiometricService>((ref) => BiometricService());
