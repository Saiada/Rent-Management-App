import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/payment_rating_mapper.dart';

abstract class OwnerPaymentsRepository {
  Future<List<OwnerPaymentItem>> getPayments({
    required String ownerId,
    required String ownerEmail,
  });

  Future<void> confirmPayment(String paymentId);

  Future<void> rejectPayment(String paymentId, String reason);
}

class MockOwnerPaymentsRepository implements OwnerPaymentsRepository {
  @override
  Future<List<OwnerPaymentItem>> getPayments({
    required String ownerId,
    required String ownerEmail,
  }) async {
    await Future.delayed(const Duration(milliseconds: 350));
    if (!isDemoAccount(ownerEmail)) {
      return const [];
    }
    return const [
      OwnerPaymentItem(
        id: 'opay-1',
        propertyTitle: 'Green View Residency',
        unitLabel: 'Flat 2B',
        tenantName: 'Samira Khan',
        tenantId: 'tenant-samira-002',
        amount: 38000,
        rentMonth: 'December 2026',
        method: 'bKash',
        submittedAt: 'Today, 12:48 PM',
        proofDescription: 'bKash payment screenshot',
        reference: 'TXN8A9201',
        status: OwnerPaymentStatus.pending,
      ),
      OwnerPaymentItem(
        id: 'opay-2',
        propertyTitle: 'Meadow Park',
        unitLabel: 'Flat 3A',
        tenantName: 'Rahim Hasan',
        tenantId: 'tenant-rahim-003',
        amount: 35000,
        rentMonth: 'December 2026',
        method: 'Cash',
        submittedAt: 'Yesterday, 6:15 PM',
        proofDescription: 'Caretaker signed cash receipt',
        reference: 'Caretaker: Abdul',
        status: OwnerPaymentStatus.pending,
      ),
      OwnerPaymentItem(
        id: 'opay-3',
        propertyTitle: 'Royal Orchid',
        unitLabel: 'Flat 6B',
        tenantName: 'Sadia Islam',
        tenantId: 'tenant-sadia-006',
        amount: 45000,
        rentMonth: 'December 2026',
        method: 'Bank Transfer',
        submittedAt: '02 Dec 2026',
        proofDescription: 'CityTouch bank transfer slip',
        reference: 'BANK-8931100',
        status: OwnerPaymentStatus.confirmed,
      ),
      OwnerPaymentItem(
        id: 'opay-4',
        propertyTitle: 'Royal Orchid',
        unitLabel: 'Flat 6B',
        tenantName: 'Sadia Islam',
        tenantId: 'tenant-sadia-006',
        amount: 45000,
        rentMonth: 'November 2026',
        method: 'bKash',
        submittedAt: '01 Nov 2026',
        proofDescription: 'bKash payment screenshot',
        reference: 'MB782001',
        status: OwnerPaymentStatus.rejected,
        rejectionReason:
            'The submitted screenshot was blurry. Please re-upload.',
      ),
    ];
  }

  @override
  Future<void> confirmPayment(String paymentId) async {}

  @override
  Future<void> rejectPayment(String paymentId, String reason) async {}
}

// NEW UPDATE (Mini Phase 3.4 - Live Firestore Owner Payment Verification)
class FirebaseOwnerPaymentsRepository implements OwnerPaymentsRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockOwnerPaymentsRepository _demoFallback;

  FirebaseOwnerPaymentsRepository({
    FirebaseFirestore? firestore,
    MockOwnerPaymentsRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockOwnerPaymentsRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<List<OwnerPaymentItem>> getPayments({
    required String ownerId,
    required String ownerEmail,
  }) async {
    if (isDemoAccount(ownerEmail)) {
      return _demoFallback.getPayments(
        ownerId: ownerId,
        ownerEmail: ownerEmail,
      );
    }
    if (ownerId.trim().isEmpty) return const [];
    final snap = await _firestore
        .collection('payments')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    return snap.docs
        .map((d) => ownerPaymentFromFirestoreMap(d.id, d.data()))
        .toList();
  }

  @override
  Future<void> confirmPayment(String paymentId) async {
    await _firestore.collection('payments').doc(paymentId).set({
      'status': OwnerPaymentStatus.confirmed.name,
      'rejectionReason': '',
      'verifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> rejectPayment(String paymentId, String reason) async {
    await _firestore.collection('payments').doc(paymentId).set({
      'status': OwnerPaymentStatus.rejected.name,
      'rejectionReason': reason,
      'verifiedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
