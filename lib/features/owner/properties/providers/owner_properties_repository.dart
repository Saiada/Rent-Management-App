import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';

abstract class OwnerPropertiesRepository {
  Future<List<OwnerPropertyItem>> getProperties(String ownerEmail);
}

// TODO(Phase 3 - Member 3): Swap MockOwnerPropertiesRepository for FirebaseOwnerPropertiesRepository
class MockOwnerPropertiesRepository implements OwnerPropertiesRepository {
  @override
  Future<List<OwnerPropertyItem>> getProperties(String ownerEmail) async {
    await Future.delayed(const Duration(milliseconds: 350));
    if (!isDemoAccount(ownerEmail)) {
      return const [];
    }
    return const [
      OwnerPropertyItem(
        id: 'prop-owner-2b',
        title: 'Green View Residency',
        unitLabel: 'Flat 2B',
        address: 'Road 5, Dhanmondi, Dhaka',
        area: 'Dhanmondi',
        bedrooms: 3,
        bathrooms: 2,
        balconies: 2,
        sqft: 1550,
        monthlyRent: 38000,
        securityDeposit: 76000,
        serviceCharge: 2500,
        amenities: ['Generator Backup', 'Lift / Elevator', '24/7 Security Guard'],
        occupied: true,
        tenantName: 'Samira Khan',
        tenantRating: 4.9,
        statusNote: 'Payment Pending Review',
        leaseLinkToken: 'gv-2b-demo',
      ),
      OwnerPropertyItem(
        id: 'prop-owner-3a',
        title: 'Meadow Park',
        unitLabel: 'Flat 3A',
        address: 'Road 12, Uttara Sector 7, Dhaka',
        area: 'Uttara',
        bedrooms: 2,
        bathrooms: 2,
        balconies: 1,
        sqft: 1200,
        monthlyRent: 35000,
        securityDeposit: 70000,
        serviceCharge: 2000,
        amenities: ['Generator Backup', 'CCTV Coverage'],
        occupied: true,
        tenantName: 'Rahim Hasan',
        tenantRating: 4.8,
        statusNote: 'Cash Proof Pending',
        leaseLinkToken: 'mp-3a-demo',
      ),
      OwnerPropertyItem(
        id: 'prop-owner-6b',
        title: 'Royal Orchid',
        unitLabel: 'Flat 6B',
        address: 'Avenue 3, Mirpur DOHS, Dhaka',
        area: 'Mirpur DOHS',
        bedrooms: 3,
        bathrooms: 2,
        balconies: 2,
        sqft: 1600,
        monthlyRent: 45000,
        securityDeposit: 90000,
        serviceCharge: 3000,
        amenities: ['Lift / Elevator', 'Car Parking', 'CCTV Coverage'],
        occupied: true,
        tenantName: 'Sadia Islam',
        tenantRating: 4.9,
        statusNote: 'Rent Paid',
        leaseLinkToken: 'ro-6b-demo',
      ),
      OwnerPropertyItem(
        id: 'prop-owner-1c',
        title: 'Palm Residency',
        unitLabel: 'Flat 1C',
        address: 'Block E, Bashundhara R/A, Dhaka',
        area: 'Bashundhara R/A',
        bedrooms: 2,
        bathrooms: 2,
        balconies: 1,
        sqft: 1150,
        monthlyRent: 30000,
        securityDeposit: 60000,
        serviceCharge: 2000,
        amenities: ['Generator Backup', '24/7 Security Guard'],
        occupied: false,
        statusNote: 'Ready to Share',
        leaseLinkToken: 'palm-1c-demo',
      ),
    ];
  }
}
