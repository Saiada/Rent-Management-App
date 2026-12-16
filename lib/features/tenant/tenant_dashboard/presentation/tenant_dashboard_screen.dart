import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/tenant_dashboard_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../notifications/providers/notifications_providers.dart';
import '../providers/dashboard_providers.dart';

class TenantDashboardScreen extends ConsumerStatefulWidget {
  const TenantDashboardScreen({super.key});

  @override
  ConsumerState<TenantDashboardScreen> createState() =>
      _TenantDashboardScreenState();
}

class _TenantDashboardScreenState extends ConsumerState<TenantDashboardScreen> {
  // UPDATED SECTION (Welcome Greeting)
  String get _greeting => 'Welcome';

  String _taka(num amount) => '৳${NumberFormat('#,##0').format(amount)}';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tenantDashboardProvider);
    // UPDATED SECTION (Dark Mode Support & Auth User Binding)
    final authUser = ref.watch(authStateProvider).value?.user;
    final notifCount = ref.watch(inAppNotificationsProvider).length;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Row(
          children: [
            AppLogo(size: 36),
            SizedBox(width: 8),
            Flexible(child: _TenantModeChip()),
          ],
        ),
        actions: [
          // UPDATED SECTION (Working Notifications & Profile Avatar Buttons)
          // UPDATED SECTION (Feedback #4 - Live Notification Badge Count)
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: notifCount > 0,
              label: Text('$notifCount'),
              child: Icon(Icons.notifications_outlined,
                  color: scheme.onSurface),
            ),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.go(AppRoutes.profile),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.lightBlue.withValues(alpha: 0.25),
                child: Text(
                  safeInitials(
                    authUser?.fullName ??
                        state.valueOrNull?.tenantFullName ??
                        'T',
                  ),
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () =>
              ref.read(tenantDashboardProvider.notifier).refresh(),
        ),
        data: (data) => RefreshIndicator(
          color: AppColors.navy,
          onRefresh: () =>
              ref.read(tenantDashboardProvider.notifier).refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _GreetingHeader(
                data: data,
                displayName: authUser?.fullName ?? data.tenantFullName,
                greeting: _greeting,
              ),
              const SizedBox(height: 16),
              // NEW UPDATE (Clean New User Empty Rental Card)
              // UPDATED SECTION (Mini Phase 4.1 - Show Quick Actions NID & Profile for all tenants)
              if (data.activeLease == null) ...[
                const _NoActiveLeaseCard(),
                const SizedBox(height: 20),
                const _QuickActions(hasActiveLease: false),
              ] else ...[
                _RentDueCard(data: data, taka: _taka),
                const SizedBox(height: 20),
                const _QuickActions(hasActiveLease: true),
                const SizedBox(height: 20),
                _LeaseCard(lease: data.activeLease!, taka: _taka),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TenantModeChip extends StatelessWidget {
  const _TenantModeChip();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'TENANT MODE',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: scheme.onSurface,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  final TenantDashboardData data;
  final String displayName;
  final String greeting;
  const _GreetingHeader({
    required this.data,
    required this.displayName,
    required this.greeting,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = data.activeLease == null
        ? 'Browse verified properties or open a lease link to get started'
        : 'Tenant at ${data.propertyName} • ${data.unitName}, ${data.area}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$greeting, $displayName',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
        ),
      ],
    );
  }
}

class _NoActiveLeaseCard extends StatelessWidget {
  const _NoActiveLeaseCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.home_work_outlined, size: 36, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              'No Active Rental Yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Explore available rentals, apply via lease link, or submit an edit request to an owner.',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () => context.go(AppRoutes.browse),
                icon: const Icon(Icons.search_rounded),
                label: const Text('Browse Available Properties'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RentDueCard extends StatelessWidget {
  final TenantDashboardData data;
  final String Function(num) taka;
  const _RentDueCard({required this.data, required this.taka});

  @override
  Widget build(BuildContext context) {
    final dueIn = data.rentDueDate.difference(DateTime.now()).inDays;
    final dueLabel = DateFormat('d MMM yyyy').format(data.rentDueDate);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Monthly Rent Due',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy)),
          const SizedBox(height: 8),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.lightBlue.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Due in $dueIn Days ($dueLabel)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w600,
                  fontSize: 13),
            ),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${taka(data.monthlyRent)} BDT / month',
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '+ ${taka(data.serviceCharge)} Building Service Charge',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '● Payment Pending • Unpaid',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                  fontSize: 13),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () => context.go(AppRoutes.payments),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Pay & Upload Slip'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.lightBlue),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () => context.go(AppRoutes.payments),
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Log Cash Payment'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final bool hasActiveLease;
  const _QuickActions({required this.hasActiveLease});

  @override
  Widget build(BuildContext context) {
    // UPDATED SECTION (Mini Phase 4.1 - Quick Action Replace Cash with NID)
    final actions = [
      (icon: Icons.receipt_long_outlined, label: 'Proof',
          route: AppRoutes.payments),
      (icon: Icons.credit_card_outlined, label: 'NID',
          route: AppRoutes.myNid),
      (icon: Icons.badge_outlined, label: 'Profile',
          route: AppRoutes.profile),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quick Actions',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy)),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final a in actions)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    final needsLease =
                        a.route.startsWith(AppRoutes.payments);
                    if (needsLease && !hasActiveLease) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              "You don't have an active lease yet."),
                        ),
                      );
                      return;
                    }
                    context.go(a.route);
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color:
                              AppColors.lightBlue.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(a.icon,
                            color: AppColors.navy, size: 26),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.navy),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _LeaseCard extends StatelessWidget {
  final LeaseDetails lease;
  final String Function(num) taka;
  const _LeaseCard({required this.lease, required this.taka});

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.apartment_rounded,
                  color: AppColors.navy),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Active Lease Details',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  lease.leaseLengthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 84,
                  height: 84,
                  color: AppColors.lightBlue.withOpacity(0.15),
                  child: const Icon(Icons.apartment_rounded,
                      color: AppColors.navy, size: 32),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lease.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lease.specs,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.mutedText, fontSize: 13),
                    ),
                    Text(
                      lease.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.lightBlue,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor:
                      AppColors.lightBlue.withOpacity(0.2),
                  child: const Icon(Icons.person_rounded,
                      color: AppColors.navy),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lease.landlordName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: Colors.amber, size: 16),
                          Expanded(
                            child: Text(
                              ' ${lease.landlordRating} • Verified Landlord',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      if (lease.landlordPhone.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.phone_outlined,
                                size: 13, color: AppColors.greenAccent),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                lease.landlordPhone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.navy,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Copy Owner Phone',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 26,
                                minHeight: 26,
                              ),
                              icon: const Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: AppColors.navy,
                              ),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: lease.landlordPhone),
                                ).catchError((_) {});
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    const SnackBar(
                                      content: Text('Phone number copied.'),
                                    ),
                                  );
                              },
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                // UPDATED SECTION (Working Owner Profile Button)
                IconButton(
                  tooltip: 'View Owner Profile',
                  icon: const Icon(Icons.person_search_outlined,
                      color: AppColors.lightBlue),
                  onPressed: () => context.push(
                    AppRoutes.ownerProfile(
                      lease.ownerId.isNotEmpty ? lease.ownerId : 'owner-rafiq',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (lease.leaseStart.isAfter(DateTime.now())) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.lightBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Upcoming Lease • Move-in ${dateFmt.format(lease.leaseStart)}',
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          _infoRow('Validity:',
              '${dateFmt.format(lease.leaseStart)} – ${dateFmt.format(lease.leaseEnd)}'),
          const SizedBox(height: 8),
          // UPDATED SECTION (Remove Escrow Wording)
          _infoRow('Security Deposit:',
              '${taka(lease.securityDeposit)} Recorded'),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => context.go(AppRoutes.history),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'View Digital Lease Agreement',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppColors.lightBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 15),
                  ),
                ),
                Icon(Icons.arrow_forward,
                    color: AppColors.lightBlue),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: AppColors.mutedText, fontSize: 13),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),
        ),
      ],
    );
  }
}