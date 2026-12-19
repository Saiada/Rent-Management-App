import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_workspace_models.dart';
import '../../leases/providers/owner_leases_providers.dart';
import '../../payments/providers/owner_payments_providers.dart';
import '../../properties/providers/owner_properties_providers.dart';

enum OwnerAttentionKind { payment, application }

class OwnerAttentionItem {
  final String id;
  final OwnerAttentionKind kind;
  final String title;
  final String subtitle;
  final String badge;

  const OwnerAttentionItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.badge,
  });
}

class OwnerDashboardSummary {
  final int totalProperties;
  final int occupiedUnits;
  final int vacantUnits;
  final int monthlyExpected;
  final int monthlyCollected;
  final int pendingPaymentAmount;
  final int pendingPaymentsCount;
  final int pendingApplicationsCount;
  final List<OwnerAttentionItem> attentionItems;

  const OwnerDashboardSummary({
    required this.totalProperties,
    required this.occupiedUnits,
    required this.vacantUnits,
    required this.monthlyExpected,
    required this.monthlyCollected,
    required this.pendingPaymentAmount,
    required this.pendingPaymentsCount,
    required this.pendingApplicationsCount,
    required this.attentionItems,
  });

  double get collectionProgress =>
      monthlyExpected <= 0 ? 0.0 : (monthlyCollected / monthlyExpected).clamp(0.0, 1.0);
}

final ownerDashboardSummaryProvider =
    Provider<AsyncValue<OwnerDashboardSummary>>((ref) {
  final propsAsync = ref.watch(ownerPropertiesProvider);
  final leasesAsync = ref.watch(ownerLeasesProvider);
  final paysAsync = ref.watch(ownerPaymentsProvider);

  if (propsAsync.isLoading && !propsAsync.hasValue ||
      leasesAsync.isLoading && !leasesAsync.hasValue ||
      paysAsync.isLoading && !paysAsync.hasValue) {
    return const AsyncLoading();
  }

  if (propsAsync.hasError) {
    return AsyncError(propsAsync.error!, propsAsync.stackTrace!);
  }
  if (leasesAsync.hasError) {
    return AsyncError(leasesAsync.error!, leasesAsync.stackTrace!);
  }
  if (paysAsync.hasError) {
    return AsyncError(paysAsync.error!, paysAsync.stackTrace!);
  }

  final props = propsAsync.valueOrNull ?? const [];
  final leases = leasesAsync.valueOrNull ?? const OwnerLeasesWorkspace();
  final pays = paysAsync.valueOrNull ?? const [];

  final activePropIds = leases.activeLeases.map((l) => l.propertyId).toSet();
  final occupied = props
      .where((p) => p.occupied || activePropIds.contains(p.id))
      .toList();
  final occupiedCount = occupied.length > leases.activeLeases.length
      ? occupied.length
      : leases.activeLeases.length;
  final vacantCount = (props.length - occupiedCount).clamp(0, props.length);
  final expectedByProp = <String, int>{
    for (final p in occupied) p.id: p.monthlyRent + p.serviceCharge,
  };
  for (final l in leases.activeLeases) {
    expectedByProp[l.propertyId] = l.monthlyRent + l.serviceCharge;
  }
  final expected = expectedByProp.values.fold<int>(0, (s, v) => s + v);

  final incomingPays = pays.where((p) => !p.isDepositReturn).toList();
  final pendingPays = incomingPays
      .where((p) => p.status == OwnerPaymentStatus.pending)
      .toList();
  final confirmedPays = incomingPays
      .where((p) => p.status == OwnerPaymentStatus.confirmed)
      .toList();
  final pendingAmount = pendingPays.fold<int>(0, (s, p) => s + p.amount);
  final collectedAmount = confirmedPays.fold<int>(0, (s, p) => s + p.amount);

  final pendingApps = leases.applications
      .where((a) =>
          a.status == OwnerApplicationStatus.pending ||
          a.status == OwnerApplicationStatus.negotiating)
      .toList();

  final attention = <OwnerAttentionItem>[
    for (final p in pendingPays)
      OwnerAttentionItem(
        id: 'att-${p.id}',
        kind: OwnerAttentionKind.payment,
        title: 'Payment Verification • ${p.propertyTitle} (${p.unitLabel})',
        subtitle: '${p.tenantName} submitted ${p.method} proof (${p.rentMonth})',
        badge: 'Verify Proof',
      ),
    for (final a in pendingApps)
      OwnerAttentionItem(
        id: 'att-${a.id}',
        kind: OwnerAttentionKind.application,
        title: a.status == OwnerApplicationStatus.negotiating
            ? 'Negotiation Request • ${a.propertyTitle} ${a.unitLabel}'
            : 'Tenant Application • ${a.propertyTitle} ${a.unitLabel}',
        subtitle: a.negotiationNote ?? '${a.tenantName} applied with verified NID',
        badge: a.status == OwnerApplicationStatus.negotiating
            ? 'Negotiating'
            : 'Needs Review',
      ),
  ];

  return AsyncData(
    OwnerDashboardSummary(
      totalProperties: props.length,
      occupiedUnits: occupiedCount,
      vacantUnits: vacantCount,
      monthlyExpected: expected,
      monthlyCollected: collectedAmount,
      pendingPaymentAmount: pendingAmount,
      pendingPaymentsCount: pendingPays.length,
      pendingApplicationsCount: pendingApps.length,
      attentionItems: attention,
    ),
  );
});
