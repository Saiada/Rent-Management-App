import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../leases/providers/owner_leases_providers.dart';
import '../../payments/providers/owner_payments_providers.dart';
import '../../properties/providers/owner_properties_providers.dart';
import '../../widgets/owner_app_bar.dart';
import '../providers/owner_dashboard_providers.dart';

class OwnerDashboardScreen extends ConsumerWidget {
  const OwnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(ownerDashboardSummaryProvider);
    final user = ref.watch(authStateProvider).value?.user;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const OwnerAppBar(title: 'Owner Dashboard'),
      body: summaryAsync.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () {
            ref.read(ownerPropertiesProvider.notifier).refresh();
            ref.read(ownerLeasesProvider.notifier).refresh();
            ref.read(ownerPaymentsProvider.notifier).refresh();
          },
        ),
        data: (summary) => RefreshIndicator(
          color: AppColors.navy,
          onRefresh: () async {
            await Future.wait([
              ref.read(ownerPropertiesProvider.notifier).refresh(),
              ref.read(ownerLeasesProvider.notifier).refresh(),
              ref.read(ownerPaymentsProvider.notifier).refresh(),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Welcome, ${user?.fullName ?? 'Owner'}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                summary.totalProperties == 0
                    ? 'Add your first property to generate a shareable lease link'
                    : '${summary.totalProperties} properties • ${summary.occupiedUnits} occupied, ${summary.vacantUnits} vacant',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 16),
              _IncomeHeroCard(summary: summary),
              const SizedBox(height: 22),
              Text(
                'Dashboard overview',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.apartment_rounded,
                      value: '${summary.totalProperties}',
                      label: 'Properties',
                      iconColor: AppColors.navy,
                      onTap: () {
                        ref.read(ownerPropertyFilterProvider.notifier).state =
                            'All';
                        context.go(AppRoutes.ownerProperties);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.people_alt_rounded,
                      value: '${summary.occupiedUnits}',
                      label: 'Occupied units',
                      iconColor: const Color(0xFF2980B9),
                      onTap: () {
                        ref.read(ownerPropertyFilterProvider.notifier).state =
                            'Occupied';
                        context.go(AppRoutes.ownerProperties);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.house_rounded,
                      value: '${summary.vacantUnits}',
                      label: 'Vacant units',
                      iconColor: AppColors.greenAccent,
                      onTap: () {
                        ref.read(ownerPropertyFilterProvider.notifier).state =
                            'Vacant';
                        context.go(AppRoutes.ownerProperties);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      icon: Icons.schedule_rounded,
                      value: summary.pendingPaymentAmount == 0
                          ? '৳ 0'
                          : formatBdt(summary.pendingPaymentAmount),
                      label: 'Pending rent',
                      iconColor: AppColors.amberAccent,
                      onTap: () => context.go(AppRoutes.ownerPayments),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Quick actions',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionTile(
                      icon: Icons.add_home_work_outlined,
                      label: 'Add property',
                      onTap: () => context.push(AppRoutes.ownerAddProperty),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickActionTile(
                      icon: Icons.assignment_turned_in_outlined,
                      label: 'Applications',
                      badgeCount: summary.pendingApplicationsCount,
                      onTap: () {
                        ref.read(ownerLeasesTabProvider.notifier).state = 1;
                        context.go(AppRoutes.ownerLeases);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickActionTile(
                      icon: Icons.badge_outlined,
                      label: 'Tenant NID',
                      onTap: () => context.push(AppRoutes.ownerTenantSearch),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickActionTile(
                      icon: Icons.alarm_outlined,
                      label: 'Reminders',
                      onTap: () => context.push(AppRoutes.ownerReminders),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Needs your attention',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (summary.attentionItems.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          context.push(AppRoutes.ownerPendingActions),
                      child: const Text('View all'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (summary.attentionItems.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: AppColors.greenAccent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                summary.totalProperties == 0
                                    ? 'Ready to list your first apartment'
                                    : 'All caught up!',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          summary.totalProperties == 0
                              ? 'Add a property to create default lease terms and share an invite link with prospective tenants.'
                              : 'No pending payment proofs or tenant applications right now.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        if (summary.totalProperties == 0) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.navy,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  context.push(AppRoutes.ownerAddProperty),
                              icon: const Icon(Icons.add),
                              label: const Text('Add First Property'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              else
                for (final item in summary.attentionItems.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        onTap: () {
                          if (item.kind == OwnerAttentionKind.payment) {
                            context.go(AppRoutes.ownerPayments);
                          } else {
                            ref.read(ownerLeasesTabProvider.notifier).state = 1;
                            context.go(AppRoutes.ownerLeases);
                          }
                        },
                        leading: CircleAvatar(
                          backgroundColor: item.kind ==
                                  OwnerAttentionKind.payment
                              ? AppColors.amberAccent.withValues(alpha: 0.15)
                              : AppColors.lightBlue.withValues(alpha: 0.18),
                          child: Icon(
                            item.kind == OwnerAttentionKind.payment
                                ? Icons.receipt_long_outlined
                                : Icons.person_add_alt_1_outlined,
                            color: item.kind == OwnerAttentionKind.payment
                                ? AppColors.amberAccent
                                : AppColors.navy,
                          ),
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          item.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IncomeHeroCard extends StatelessWidget {
  final OwnerDashboardSummary summary;
  const _IncomeHeroCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final pct = (summary.collectionProgress * 100).round();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'MONTHLY RENTAL INCOME',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$pct% collected',
                  style: const TextStyle(
                    color: AppColors.greenAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            formatBdt(summary.monthlyCollected),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Expected monthly roll: ${formatBdt(summary.monthlyExpected)}',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: summary.collectionProgress,
              minHeight: 7,
              backgroundColor: Colors.white24,
              color: AppColors.greenAccent,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: iconColor.withValues(alpha: 0.14),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badgeCount;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Badge(
                isLabelVisible: badgeCount > 0,
                label: Text('$badgeCount'),
                child: Icon(icon, color: scheme.primary, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
