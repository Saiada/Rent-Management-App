import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_workspace_models.dart';
import '../../../auth/providers/auth_providers.dart';
import 'owner_payments_repository.dart';

// TODO(Phase 3 - Member 3): Swap MockOwnerPaymentsRepository for FirebaseOwnerPaymentsRepository
final ownerPaymentsRepositoryProvider = Provider<OwnerPaymentsRepository>(
  (ref) => MockOwnerPaymentsRepository(),
);

<<<<<<< HEAD
final _ownerPaymentsScopeProvider =
    Provider<({String id, String name, String email})>((ref) {
  final user = ref.watch(authStateProvider).value?.user;
  return (
    id: user?.id ?? '',
    name: user?.fullName ?? 'Property Owner',
    email: user?.email ?? '',
  );
=======
final _ownerEmailProvider = Provider<String>((ref) {
  return ref.watch(authStateProvider).value?.user?.email ?? '';
>>>>>>> parent of 9bcdfe7 (Samia 2)
});

final ownerPaymentsProvider =
    AsyncNotifierProvider<OwnerPaymentsNotifier, List<OwnerPaymentItem>>(
  OwnerPaymentsNotifier.new,
);

class OwnerPaymentsNotifier extends AsyncNotifier<List<OwnerPaymentItem>> {
  final Map<String, List<OwnerPaymentItem>> _overrides = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  @override
  Future<List<OwnerPaymentItem>> build() async {
<<<<<<< HEAD
    final scope = ref.watch(_ownerPaymentsScopeProvider);
    final repo = ref.watch(ownerPaymentsRepositoryProvider);
    _sub?.cancel();
    if (!isFlutterTest &&
        FirebaseBootstrap.isReady &&
        !isDemoAccount(scope.email) &&
        scope.id.isNotEmpty) {
      _sub = FirebaseFirestore.instance
          .collection('payments')
          .where('ownerId', isEqualTo: scope.id)
          .snapshots()
          .listen((_) async {
        _overrides.remove(scope.email);
        try {
          final fresh = await repo.getPayments(
            ownerId: scope.id,
            ownerEmail: scope.email,
          );
          state = AsyncData(fresh);
        } catch (_) {}
      });
      ref.onDispose(() => _sub?.cancel());
    }
    if (_overrides.containsKey(scope.email)) {
      return _overrides[scope.email]!;
    }
    return repo.getPayments(
      ownerId: scope.id,
      ownerEmail: scope.email,
    );
=======
    final email = ref.watch(_ownerEmailProvider);
    if (_overrides.containsKey(email)) {
      return _overrides[email]!;
    }
    return ref.watch(ownerPaymentsRepositoryProvider).getPayments(email);
>>>>>>> parent of 9bcdfe7 (Samia 2)
  }

  Future<void> refresh() async {
    final email = ref.read(_ownerEmailProvider);
    _overrides.remove(email);
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(ownerPaymentsRepositoryProvider).getPayments(email),
    );
  }

  Future<void> confirmPayment(String paymentId) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = [
      for (final p in current)
        if (p.id == paymentId)
          p.copyWith(status: OwnerPaymentStatus.confirmed, rejectionReason: '')
        else
          p,
    ];
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> rejectPayment(String paymentId, String reason) async {
    final email = ref.read(_ownerEmailProvider);
    final current = state.valueOrNull ?? await future;
    final updated = [
      for (final p in current)
        if (p.id == paymentId)
          p.copyWith(
            status: OwnerPaymentStatus.rejected,
            rejectionReason: reason,
          )
        else
          p,
    ];
    _overrides[email] = updated;
    state = AsyncData(updated);
  }

  Future<void> submitDepositReturn({
    required OwnerActiveLease lease,
    required int amount,
    required String method,
    required String paidAtLabel,
    String? reference,
    required String attachmentName,
    Uint8List? attachmentBytes,
  }) async {
    final scope = ref.read(_ownerPaymentsScopeProvider);
    final repo = ref.read(ownerPaymentsRepositoryProvider);
    final current = state.valueOrNull ?? await future;
    final created = await repo.submitDepositReturn(
      lease: lease,
      ownerId: scope.id,
      ownerName: scope.name,
      amount: amount,
      method: method,
      paidAtLabel: paidAtLabel,
      reference: reference,
      attachmentName: attachmentName,
      attachmentBytes: attachmentBytes,
    );
    final updated = [created, ...current];
    _overrides[scope.email] = updated;
    state = AsyncData(updated);
  }
}
