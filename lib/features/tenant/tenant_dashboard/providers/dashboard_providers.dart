import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/tenant_dashboard_models.dart';
import '../../../../core/services/firebase_bootstrap.dart';
import '../../../../core/services/runtime_env.dart';
import '../../../auth/providers/auth_providers.dart';
import 'dashboard_repository.dart';

// UPDATED SECTION (Mini Phase 3.3 - Live Firestore Dashboard when Firebase is active)
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    return FirebaseDashboardRepository();
  }
  return MockDashboardRepository();
});

final _dashboardUserScopeProvider =
    Provider<({String id, String email, String fullName})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (
    id: user?.id ?? 'tenant-demo-001',
    email: user?.email ?? '',
    fullName: user?.fullName ?? '',
  );
});

final currentTenantIdProvider = Provider<String>((ref) {
  return ref.watch(_dashboardUserScopeProvider).id;
});

final tenantDashboardProvider =
    AsyncNotifierProvider<TenantDashboardNotifier, TenantDashboardData>(
  TenantDashboardNotifier.new,
);

class TenantDashboardNotifier extends AsyncNotifier<TenantDashboardData> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  @override
  Future<TenantDashboardData> build() {
    final repo = ref.watch(dashboardRepositoryProvider);
    final scope = ref.watch(_dashboardUserScopeProvider);
    _sub?.cancel();
    if (!isFlutterTest &&
        FirebaseBootstrap.isReady &&
        !isDemoAccount(scope.email) &&
        scope.id.isNotEmpty) {
      _sub = FirebaseFirestore.instance
          .collection('agreements')
          .where('tenantId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) async {
        try {
          final latest = await repo.getDashboardData(
            scope.id,
            email: scope.email,
            fullName: scope.fullName,
          );
          state = AsyncData(latest);
        } catch (_) {}
      });
      ref.onDispose(() => _sub?.cancel());
    }
    return repo.getDashboardData(
      scope.id,
      email: scope.email,
      fullName: scope.fullName,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final repo = ref.read(dashboardRepositoryProvider);
      final scope = ref.read(_dashboardUserScopeProvider);
      return repo.getDashboardData(
        scope.id,
        email: scope.email,
        fullName: scope.fullName,
      );
    });
  }
}
