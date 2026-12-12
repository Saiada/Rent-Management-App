import '../../../../core/models/agreement_model.dart';
import '../../../../core/models/payment_model.dart';
import '../../../../core/models/property_model.dart';

class OwnerDashboardSummary {
  final int expectedMonthlyIncome;
  final int collectedMonthlyIncome;
  final int pendingAmount;
  final int pendingCount;
  final int overdueCount;
  final int activePropertiesCount;
  final int occupiedUnitsCount;
  final int vacantUnitsCount;
  final int activeAgreementsCount;

  const OwnerDashboardSummary({
    required this.expectedMonthlyIncome,
    required this.collectedMonthlyIncome,
    required this.pendingAmount,
    required this.pendingCount,
    required this.overdueCount,
    required this.activePropertiesCount,
    required this.occupiedUnitsCount,
    required this.vacantUnitsCount,
    required this.activeAgreementsCount,
  });

  double get collectionRatio {
    if (expectedMonthlyIncome <= 0) return 0.0;
    return (collectedMonthlyIncome / expectedMonthlyIncome).clamp(0.0, 1.0);
  }
}

class OwnerFinanceCalculator {
  static String billingMonthFor(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    return '${date.year}-$m';
  }

  /// Calculates real Owner financial & occupancy metrics from live Firestore
  /// records. Confirmed payments are deduplicated by `(agreementId, billingMonth)`
  /// so each billing cycle is counted at most once.
  static OwnerDashboardSummary compute({
    required List<PropertyModel> properties,
    required List<RentalAgreementModel> agreements,
    required List<PaymentModel> payments,
    required DateTime now,
  }) {
    final currentMonth = billingMonthFor(now);

    final activeProperties =
        properties.where((p) => p.status != PropertyStatus.archived).toList();
    final occupiedCount =
        activeProperties.where((p) => p.status == PropertyStatus.occupied).length;
    final vacantCount =
        activeProperties.where((p) => p.status == PropertyStatus.available).length;

    final activeAgreements =
        agreements.where((a) => a.status == AgreementStatus.active).toList();
    final expectedIncome = activeAgreements.fold<int>(
      0,
      (sum, a) => sum + a.totalMonthlyDue,
    );

    final confirmedKeys = <String>{};
    int collectedIncome = 0;
    int pendingAmount = 0;
    int pendingCount = 0;

    for (final p in payments) {
      if (p.status == PaymentStatus.pending) {
        pendingAmount += p.amount;
        pendingCount++;
        continue;
      }
      if (p.status == PaymentStatus.confirmed &&
          p.billingMonth == currentMonth) {
        final dedupKey = '${p.agreementId}_${p.billingMonth}';
        if (confirmedKeys.add(dedupKey)) {
          collectedIncome += p.amount;
        }
      }
    }

    int overdueCount = 0;
    for (final agr in activeAgreements) {
      final hasStarted = !agr.startDate.isAfter(now);
      final pastDueDay = now.day > agr.rentDueDay;
      final paidThisMonth = confirmedKeys.contains('${agr.id}_$currentMonth');
      if (hasStarted && pastDueDay && !paidThisMonth) {
        overdueCount++;
      }
    }

    return OwnerDashboardSummary(
      expectedMonthlyIncome: expectedIncome,
      collectedMonthlyIncome: collectedIncome,
      pendingAmount: pendingAmount,
      pendingCount: pendingCount,
      overdueCount: overdueCount,
      activePropertiesCount: activeProperties.length,
      occupiedUnitsCount: occupiedCount,
      vacantUnitsCount: vacantCount,
      activeAgreementsCount: activeAgreements.length,
    );
  }
}
