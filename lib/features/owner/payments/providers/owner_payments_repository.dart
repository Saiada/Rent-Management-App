import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';

abstract class OwnerPaymentsRepository {
  Future<List<OwnerPaymentItem>> getPayments(String ownerEmail);
}

// TODO(Phase 3 - Member 3): Swap MockOwnerPaymentsRepository for FirebaseOwnerPaymentsRepository
class MockOwnerPaymentsRepository implements OwnerPaymentsRepository {
  @override
  Future<List<OwnerPaymentItem>> getPayments(String ownerEmail) async {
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
        rejectionReason: 'The submitted screenshot was blurry. Please re-upload.',
      ),
    ];
  }
}
