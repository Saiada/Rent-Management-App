import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/tenant_dashboard_models.dart';
import '../../../../core/services/lease_firestore_mapper.dart';

abstract class DashboardRepository {
  Future<TenantDashboardData> getDashboardData(
    String tenantId, {
    String? email,
    String? fullName,
  });
}

class MockDashboardRepository implements DashboardRepository {
  @override
  Future<TenantDashboardData> getDashboardData(
    String tenantId, {
    String? email,
    String? fullName,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));

    // NEW UPDATE (Single Demo Account vs Clean User State)
    if (!isDemoAccount(email ?? tenantId)) {
      return TenantDashboardData(
        tenantFullName: (fullName ?? '').trim().isNotEmpty
            ? fullName!.trim()
            : (tenantId.contains('@') ? tenantId.split('@').first : 'Tenant'),
        propertyName: '',
        unitName: '',
        area: '',
        monthlyRent: 0,
        serviceCharge: 0,
        rentDueDate: DateTime.now(),
        rentPaid: true,
        activeLease: null,
        ledger: const [],
      );
    }

    return TenantDashboardData(
      tenantFullName: 'Kamrul Hassan',
      propertyName: 'Skyline Terrace',
      unitName: 'Apt 5C',
      area: 'Banani',
      monthlyRent: 75000,
      serviceCharge: 8000,
      rentDueDate: DateTime.now().add(const Duration(days: 5)),
      rentPaid: false,
      activeLease: LeaseDetails(
        propertyPhotoUrl: '',
        title: 'Skyline Terrace • Apt 5C',
        specs: '3 Bed • 3 Bath • 2,100 sqft',
        address: 'Banani Block D, Dhaka',
        leaseLengthLabel: '1 Year Lease',
        landlordName: 'Engr. Rafiqul Islam',
        landlordPhotoUrl: '',
        landlordRating: 4.92,
        leaseStart: DateTime(2026, 5, 1),
        leaseEnd: DateTime(2027, 4, 30),
        securityDeposit: 150000,
      ),
      ledger: const [
        LedgerEntry(
          type: LedgerEntryType.payment,
          title: 'Last Month Rent Paid — ৳75,000',
          detail: 'CityTouch Transfer #CTX9948201\nApproved by Rafiqul Islam',
          date: null,
        ),
        LedgerEntry(
          type: LedgerEntryType.notice,
          title: 'Building Advisory — Saturday',
          detail:
              'Water pump maintenance scheduled on Saturday 10 AM by caretaker Abdul.',
        ),
      ],
    );
  }
}

// NEW UPDATE (Mini Phase 3.3 - Live Firestore Tenant Active Lease Dashboard)
class FirebaseDashboardRepository implements DashboardRepository {
  final FirebaseFirestore? _firestoreOverride;
  final MockDashboardRepository _demoFallback;

  FirebaseDashboardRepository({
    FirebaseFirestore? firestore,
    MockDashboardRepository? demoFallback,
  })  : _firestoreOverride = firestore,
        _demoFallback = demoFallback ?? MockDashboardRepository();

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<TenantDashboardData> getDashboardData(
    String tenantId, {
    String? email,
    String? fullName,
  }) async {
    if (isDemoAccount(email ?? tenantId)) {
      return _demoFallback.getDashboardData(
        tenantId,
        email: email,
        fullName: fullName,
      );
    }

    final displayName =
        (fullName ?? '').trim().isNotEmpty ? fullName!.trim() : 'Tenant';
    if (tenantId.trim().isEmpty) {
      return tenantDashboardFromAgreementMap(tenantFullName: displayName);
    }

    final snap = await _firestore
        .collection('agreements')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    Map<String, dynamic>? activeDoc;
    for (final doc in snap.docs) {
      final data = doc.data();
      if ((data['status'] as String? ?? 'active') == 'active') {
        activeDoc = data;
        break;
      }
    }

    return tenantDashboardFromAgreementMap(
      tenantFullName: displayName,
      activeAgreement: activeDoc,
    );
  }
}
