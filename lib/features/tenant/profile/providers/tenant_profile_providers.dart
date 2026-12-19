import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/models/tenant_profile_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'tenant_profile_repository.dart';

// Swap mock for Firebase here. ONLY change needed.
final tenantProfileRepositoryProvider = Provider<TenantProfileRepository>(
  (ref) => MockTenantProfileRepository(),
);

final profileTenantIdProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return user?.id ?? 'tenant-demo-001';
});

final tenantProfileProvider =
    AsyncNotifierProvider<TenantProfileNotifier, TenantProfileData>(
  TenantProfileNotifier.new,
);

class TenantProfileNotifier extends AsyncNotifier<TenantProfileData> {
  @override
  Future<TenantProfileData> build() {
    final repo = ref.watch(tenantProfileRepositoryProvider);
    return repo.getProfile(ref.watch(profileTenantIdProvider));
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref
        .read(tenantProfileRepositoryProvider)
        .getProfile(ref.read(profileTenantIdProvider)));
  }
}

// ── Persisted settings toggles ──
abstract class _BoolSettingNotifier extends Notifier<bool> {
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

class RentRemindersNotifier extends _BoolSettingNotifier {
  @override
  String get key => 'setting_rent_reminders';
  @override
  bool get fallback => true;
}

class ReceiptAutoDownloadNotifier extends _BoolSettingNotifier {
  @override
  String get key => 'setting_receipt_auto_download';
  @override
  bool get fallback => true;
}

final rentRemindersProvider =
    NotifierProvider<RentRemindersNotifier, bool>(RentRemindersNotifier.new);
final receiptAutoDownloadProvider = NotifierProvider<ReceiptAutoDownloadNotifier,
    bool>(ReceiptAutoDownloadNotifier.new);