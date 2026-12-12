import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

class BiometricOutcome {
  final bool authenticated;
  final String method;
  final String? message;

  const BiometricOutcome({
    required this.authenticated,
    required this.method,
    this.message,
  });
}

/// Device biometric confirmation wrapper (fingerprint / device credentials).
/// Note: Biometric authentication is device-level confirmation, not a legally
/// certified electronic signature.
class BiometricService {
  final LocalAuthentication _auth;

  BiometricService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  Future<BiometricOutcome> authenticate({required String reason}) async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!supported && !canCheck) {
        return const BiometricOutcome(
          authenticated: false,
          method: 'unsupported',
          message:
              'Biometric or screen lock authentication is unavailable on this device.',
        );
      }

      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      return BiometricOutcome(
        authenticated: ok,
        method: canCheck ? 'biometric' : 'device_pin',
        message: ok ? null : 'Authentication was cancelled.',
      );
    } catch (_) {
      return const BiometricOutcome(
        authenticated: false,
        method: 'error',
        message:
            'Could not complete biometric verification on this device/browser.',
      );
    }
  }
}

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => BiometricService(),
);
