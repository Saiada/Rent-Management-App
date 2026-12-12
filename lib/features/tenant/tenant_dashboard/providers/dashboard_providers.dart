import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/tenant_dashboard_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'dashboard_repository.dart';

// When Firebase is ready: swap MockDashboardRepository for
// FirebaseDashboardRepository here. That is the ONLY change needed.
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return MockDashboardRepository();
});

// Now driven by the logged-in user. Falls back to the demo id only
// while the auth state is still loading.
final currentTenantIdProvider = Provider<String>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return user?.id ?? 'tenant-demo-001';
});

final tenantDashboardProvider =
    AsyncNotifierProvider<TenantDashboardNotifier, TenantDashboardData>(
  TenantDashboardNotifier.new,
);

class TenantDashboardNotifier extends AsyncNotifier<TenantDashboardData> {
  @override
  Future<TenantDashboardData> build() {
    final repo = ref.watch(dashboardRepositoryProvider);
    final tenantId = ref.watch(currentTenantIdProvider);
    return repo.getDashboardData(tenantId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final repo = ref.read(dashboardRepositoryProvider);
      return repo.getDashboardData(ref.read(currentTenantIdProvider));
    });
  }
}