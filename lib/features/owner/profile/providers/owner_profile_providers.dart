import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class _OwnerBoolSettingNotifier extends Notifier<bool> {
  String get key;
  bool get fallback;

  @override
  bool build() {
    Future.microtask(_load);
    return fallback;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(key) ?? fallback;
  }

  Future<void> setValue(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }
}

class OwnerPaymentAlertsNotifier extends _OwnerBoolSettingNotifier {
  @override
  String get key => 'owner_setting_payment_alerts';
  @override
  bool get fallback => true;
}

class OwnerLeaseAlertsNotifier extends _OwnerBoolSettingNotifier {
  @override
  String get key => 'owner_setting_lease_alerts';
  @override
  bool get fallback => true;
}

final ownerPaymentAlertsProvider =
    NotifierProvider<OwnerPaymentAlertsNotifier, bool>(
  OwnerPaymentAlertsNotifier.new,
);

final ownerLeaseAlertsProvider =
    NotifierProvider<OwnerLeaseAlertsNotifier, bool>(
  OwnerLeaseAlertsNotifier.new,
);
