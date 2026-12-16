import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/auth_models.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/biometric_service.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/lease_communication_sheet.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../ratings/presentation/rate_user_sheet.dart';
import '../providers/tenant_history_providers.dart';
import 'tenant_active_lease_detail_screen.dart';

class TenantHistoryScreen extends ConsumerStatefulWidget {
  const TenantHistoryScreen({super.key});

  @override
  ConsumerState<TenantHistoryScreen> createState() =>
      _TenantHistoryScreenState();
}

class _TenantHistoryScreenState extends ConsumerState<TenantHistoryScreen> {
  String _taka(num amount) => '৳${NumberFormat('#,##0').format(amount)}';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tenantHistoryProvider);
    // UPDATED SECTION (Feedback #4 - Sync History Tab with Notifications)
    final tab = ref.watch(tenantHistoryTabProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: state.when(
          loading: () => const LoadingView(),
          error: (err, _) => ErrorView(
            message: err.toString(),
            onRetry: () =>
                ref.read(tenantHistoryProvider.notifier).refresh(),
          ),
          data: (data) => RefreshIndicator(
            color: AppColors.navy,
            onRefresh: () =>
                ref.read(tenantHistoryProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _TabSwitch(
                  tab: tab,
                  onChanged: (i) =>
                      ref.read(tenantHistoryTabProvider.notifier).state = i,
                ),
                const SizedBox(height: 16),
                if (tab == 0)
                  _AgreementsTab(data: data, taka: _taka)
                else if (tab == 1)
                  _PaymentsTab(data: data)
                else
                  _RequestedLeasesTab(data: data, taka: _taka),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabSwitch extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onChanged;
  const _TabSwitch({required this.tab, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    // UPDATED SECTION (Requested Lease Panel & Dark Mode)
    final scheme = Theme.of(context).colorScheme;
    const labels = ['Agreements', 'Payments', 'Requested Lease'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  decoration: BoxDecoration(
                    color: tab == i ? scheme.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: tab == i
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color:
                          tab == i ? scheme.onSurface : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AgreementsTab extends StatelessWidget {
  final TenantHistoryData data;
  final String Function(num) taka;
  const _AgreementsTab({required this.data, required this.taka});

  @override
  Widget build(BuildContext context) {
    final lease = data.activeLease;
    // UPDATED SECTION (Dark Mode Support & Empty Agreements State)
    final scheme = Theme.of(context).colorScheme;
    if (lease == null && data.pastTenancies.isEmpty) {
      return Column(
        children: [
          const EmptyView(
            message:
                'No rental agreements yet. Browse properties or open a lease link to apply.',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => context.go(AppRoutes.browse),
            icon: const Icon(Icons.search_rounded),
            label: const Text('Browse Properties'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _protectionBanner(context),
        const SizedBox(height: 16),
        if (lease != null) ...[
          // UPDATED SECTION (Mini Phase 2.1 - Vacate Notice status)
          _ActiveLeaseCard(
            lease: lease,
            taka: taka,
            vacateNoticeSubmitted: data.vacateNoticeSubmitted,
          ),
          const SizedBox(height: 20),
        ],
        Text(
          'Past Tenancies (${data.pastTenancies.length})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface),
        ),
        const SizedBox(height: 12),
        for (final t in data.pastTenancies)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PastTenancyCard(t: t),
          ),
      ],
    );
  }

  // UPDATED SECTION (Remove Escrow Wording)
  Widget _protectionBanner(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFE3F6EC),
            child: Icon(Icons.shield_outlined, color: AppColors.greenAccent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Verified Agreement Record',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface)),
                const SizedBox(height: 4),
                Text(
                  'Your security deposit and agreed monthly terms are documented in your shared digital lease record.',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveLeaseCard extends ConsumerWidget {
  final ActiveLeaseInfo lease;
  final String Function(num) taka;
  // NEW UPDATE (Mini Phase 2.1 - 2-Month Vacate Notice flag)
  final bool vacateNoticeSubmitted;
  const _ActiveLeaseCard({
    required this.lease,
    required this.taka,
    this.vacateNoticeSubmitted = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final total = lease.totalMonths;
    final completed =
        ((now.difference(lease.leaseStart).inDays) / 30).floor().clamp(0, total);
    final remaining = (total - completed).clamp(0, total);
    final fmt = DateFormat('dd MMM yyyy');
    final progress = total == 0 ? 0.0 : completed / total;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo header
          Container(
            height: 170,
            decoration: BoxDecoration(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              color: AppColors.navy,
              image: lease.photoUrl.isEmpty
                  ? null
                  : DecorationImage(
                      image: NetworkImage(lease.photoUrl), fit: BoxFit.cover),
            ),
            child: Stack(
              children: [
                if (lease.photoUrl.isEmpty)
                  const Center(
                    child: Icon(Icons.apartment_rounded,
                        color: Colors.white24, size: 64),
                  ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.greenAccent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('● ACTIVE & LEGALLY BOUND',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11)),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CURRENT RESIDENCE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              letterSpacing: 1)),
                      Text(lease.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 18, color: AppColors.lightBlue),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(lease.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy)),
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
                        backgroundColor: AppColors.navy,
                        child: Text(
                          lease.landlordName
                              .split(' ')
                              .map((p) => p[0])
                              .take(2)
                              .join()
                              .toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(lease.landlordName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.navy)),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.verified,
                                    size: 16, color: AppColors.lightBlue),
                              ],
                            ),
                            Text(
                              'Primary Landlord • ★ ${lease.landlordRating} Rating',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.mutedText, fontSize: 12),
                            ),
                            if (lease.ownerPhone.trim().isNotEmpty)
                              Row(
                                children: [
                                  const Icon(Icons.phone_outlined,
                                      size: 13, color: AppColors.greenAccent),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      lease.ownerPhone,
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
                                        ClipboardData(text: lease.ownerPhone),
                                      ).catchError((_) {});
                                      ScaffoldMessenger.of(context)
                                        ..clearSnackBars()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Phone number copied.'),
                                          ),
                                        );
                                    },
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      // UPDATED SECTION (Working Owner Profile Button)
                      IconButton(
                        tooltip: 'View Owner Profile',
                        icon: const Icon(Icons.person_search_outlined,
                            color: AppColors.navy),
                        onPressed: () => context.push(
                          AppRoutes.ownerProfile(
                            lease.ownerId.isNotEmpty
                                ? lease.ownerId
                                : 'owner-rafiq',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _moneyTile('Monthly Rent',
                          '${taka(lease.monthlyRent)}/mo', 'Service charge: ${taka(lease.serviceCharge)}'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      // UPDATED SECTION (Remove Escrow Wording)
                      child: _moneyTile(
                          'Security Deposit',
                          formatBdt(lease.escrowDeposit, withSpace: false),
                          'Refundable Deposit'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.pageBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Lease Term Period',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: AppColors.mutedText)),
                          ),
                          Text('$total MONTHS',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(fmt.format(lease.leaseStart),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.navy)),
                          ),
                          const Icon(Icons.arrow_forward,
                              size: 16, color: AppColors.mutedText),
                          Expanded(
                            child: Text(fmt.format(lease.leaseEnd),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.navy)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: Colors.white,
                          valueColor:
                              const AlwaysStoppedAnimation(AppColors.lightBlue),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text('$completed months completed',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.mutedText, fontSize: 12)),
                          ),
                          Text('$remaining months remaining',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.mutedText, fontSize: 12)),
                        ],
                      ),
                    ],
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
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'Downloading certified deed (demo — PDF arrives with the backend).')),
                      );
                    },
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Download Certified Deed (PDF)'),
                  ),
                ),
                const SizedBox(height: 8),
                // NEW UPDATE (Mutual Ratings — Rate Owner & Facilities)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => showRateUserSheet(
                      context: context,
                      ref: ref,
                      agreementId: lease.agreementId.isNotEmpty
                          ? lease.agreementId
                          : 'lease-demo-001',
                      propertyId: lease.propertyId.isNotEmpty
                          ? lease.propertyId
                          : 'prop-001',
                      toUid: lease.ownerId.isNotEmpty
                          ? lease.ownerId
                          : 'owner-rafiq',
                      targetName: lease.landlordName,
                      fromRole: AccountType.tenant,
                    ),
                    icon: const Icon(Icons.star_outline_rounded),
                    label: const Text('Rate Owner & Facilities'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      // UPDATED SECTION (Mini Phase 2.1 - Show Vacate Notice Submitted state)
                      child: vacateNoticeSubmitted
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle_outline,
                                      color: AppColors.greenAccent, size: 18),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      lease.vacateAcceptedByOwner
                                          ? 'Vacate Accepted by Owner ✓ (${fmt.format(lease.leaseEnd)})'
                                          : '2-Month Vacate Notice Submitted ✓',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.greenAccent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : InkWell(
                              onTap: () => _confirmVacate(context, ref),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.logout,
                                        color: Colors.red, size: 18),
                                    SizedBox(width: 6),
                                    Flexible(
                                      child: Text('Submit Notice to Vacate',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color: Colors.red,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                TenantActiveLeaseDetailScreen(lease: lease),
                          ),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.policy_outlined,
                                  color: AppColors.lightBlue, size: 18),
                              SizedBox(width: 6),
                              Flexible(
                                child: Text('View Clauses',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: AppColors.lightBlue,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyTile(String label, String value, String note) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy)),
          const SizedBox(height: 2),
          Text(note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.greenAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // UPDATED SECTION (Mini Phase 2.1 - Wire 2-Month Vacate Notice provider)
  void _confirmVacate(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Notice to Vacate?'),
        content: const Text(
            'This sends a 2-month notice to your landlord through Rentley and unlocks accepting advance leases once approved.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(tenantHistoryProvider.notifier).submitVacateNotice();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  const SnackBar(
                      content:
                          Text('2-month notice to vacate sent to your landlord.')),
                );
            },
            child: const Text('Submit Notice'),
          ),
        ],
      ),
    );
  }
}

class _PastTenancyCard extends StatelessWidget {
  final PastTenancy t;
  const _PastTenancyCard({required this.t});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.lightBlue.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.apartment_rounded,
                color: AppColors.navy, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.navy)),
                Text('${t.periodLabel} • ${t.durationLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 12)),
              ],
            ),
          ),
          if (t.depositReturned)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F6EC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text('Deposit Returned',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Color(0xFF1E9E5A),
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            ),
        ],
      ),
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  final TenantHistoryData data;
  const _PaymentsTab({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.payments.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Text('No payment history yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedText)),
      );
    }
    return Column(
      children: [
        for (final p in data.payments)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                        p.isCash
                            ? Icons.payments_outlined
                            : Icons.receipt_long_outlined,
                        color: AppColors.navy,
                        size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.amountLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                                fontSize: 15)),
                        Text('${p.methodLabel} • ${p.dateLabel}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 12)),
                        if (p.status == PaymentStatusKind.rejected &&
                            p.rejectionReason.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Reason: ${p.rejectionReason}',
                            style: const TextStyle(
                              color: AppColors.redAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _statusChip(p.status),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _statusChip(PaymentStatusKind status) {
    final (label, color) = switch (status) {
      PaymentStatusKind.pending => ('PENDING', AppColors.lightBlue),
      PaymentStatusKind.approved => ('APPROVED', AppColors.greenAccent),
      PaymentStatusKind.cashConfirmed =>
        ('CASH CONFIRMED', AppColors.greenAccent),
      PaymentStatusKind.rejected => ('REJECTED', AppColors.redAccent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 10)),
    );
  }
}

// NEW UPDATE (Requested Lease Panel)
class _RequestedLeasesTab extends ConsumerWidget {
  final TenantHistoryData data;
  final String Function(num) taka;
  const _RequestedLeasesTab({required this.data, required this.taka});

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    RequestedLeaseItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Lease Request?'),
        content: Text(
          'Cancel your lease request for ${item.propertyTitle} (${item.landlordName})? You can apply again later if the apartment stays available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Request'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref
        .read(tenantHistoryProvider.notifier)
        .cancelRequestedLease(item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Lease request cancelled.')),
      );
  }

  // NEW UPDATE (Mini Phase 4.1 - Tenant Reply in Negotiation Thread & Phone Toggle)
  Future<void> _openReplyDialog(
    BuildContext context,
    WidgetRef ref,
    RequestedLeaseItem item,
  ) async {
    final res = await showDialog<
        ({String message, int? proposedRent, bool sharePhone})>(
      context: context,
      builder: (_) => _NegotiationReplyDialog(
        landlordName: item.landlordName,
        initialSharePhone: item.sharePhoneBeforeApproval,
      ),
    );
    if (res == null || !context.mounted) return;
    await ref.read(tenantHistoryProvider.notifier).replyToNegotiation(
          requestId: item.id,
          message: res.message,
          proposedRent: res.proposedRent,
          sharePhone: res.sharePhone,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text('Reply sent to ${item.landlordName}.')),
      );
  }

  Future<void> _openMessagesSheet(
    BuildContext context,
    WidgetRef ref,
    RequestedLeaseItem item,
  ) async {
    final tenantName =
        ref.read(authStateProvider).value?.user?.fullName ?? 'Tenant';
    await LeaseCommunicationSheet.show(
      context,
      title: 'Messages • ${item.landlordName}',
      subtitle: item.propertyTitle,
      currentUserRole: 'tenant',
      currentUserName: tenantName,
      initialMessages: item.messages,
      canWrite: item.canCancel,
      initialSharePhone: item.sharePhoneBeforeApproval,
      sharePhoneLabel: 'Share my phone number with owner',
      initialProposedRent: item.counterOfferRent,
      onSend: ({
        required String message,
        int? proposedRent,
        required bool sharePhone,
      }) =>
          ref.read(tenantHistoryProvider.notifier).replyToNegotiation(
                requestId: item.id,
                message: message,
                proposedRent: proposedRent,
                sharePhone: sharePhone,
              ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final hasActive = data.activeLease != null;
    final bannerText = hasActive
        ? 'One Active Lease Rule: You already have an active lease (${data.activeLease!.title}). Only one active lease is allowed at a time — you can cancel pending requests below.'
        : 'You can apply for multiple properties and cancel any request anytime. Only one lease can become active at a time.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: const Border(
              left: BorderSide(color: AppColors.lightBlue, width: 4),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: AppColors.lightBlue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  bannerText,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (data.requestedLeases.isEmpty) ...[
          const EmptyView(
            message:
                'No requested leases yet. Apply to properties or send a negotiation request to track them here.',
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
              ),
              onPressed: () => context.go(AppRoutes.browse),
              icon: const Icon(Icons.search_rounded),
              label: const Text('Browse Properties'),
            ),
          ),
        ] else ...[
          Text(
            'Requested Leases (${data.requestedLeases.length})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in data.requestedLeases)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.propertyTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _requestStatusBadge(item),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Owner: ${item.landlordName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          '${taka(item.monthlyRent)}/mo',
                          style: TextStyle(
                            color: scheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Requested on ${item.requestedAtLabel} • Move-in: ${item.requestedMoveInMonth}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    // NEW UPDATE (Mini Phase 4.1 - Phone Privacy Status)
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          (item.status == LeaseRequestStatus.approved ||
                                  item.status ==
                                      LeaseRequestStatus.ownerApproved ||
                                  item.sharePhoneBeforeApproval)
                              ? Icons.phone_enabled_outlined
                              : Icons.lock_outline,
                          size: 13,
                          color: (item.status == LeaseRequestStatus.approved ||
                                  item.status ==
                                      LeaseRequestStatus.ownerApproved ||
                                  item.sharePhoneBeforeApproval)
                              ? AppColors.greenAccent
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            (item.status == LeaseRequestStatus.approved ||
                                    item.status ==
                                        LeaseRequestStatus.ownerApproved ||
                                    item.sharePhoneBeforeApproval)
                                ? 'Phone number shared with owner'
                                : 'Phone hidden until approval — use thread to message',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.ownerPhone.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.call_outlined,
                              size: 13, color: AppColors.greenAccent),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Owner Phone: ${item.ownerPhone}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurface,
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
                            icon: Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: scheme.primary,
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: item.ownerPhone),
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
                    if (item.messages.isNotEmpty) ...[
                      // NEW UPDATE (Mini Phase 4.1 - Initial Communication Thread)
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Negotiation Thread (${item.messages.length})',
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (final m in item.messages)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '${m.senderRole == 'owner' ? 'Owner' : 'You'} (${m.timestampLabel}): ${m.message}${m.proposedRent != null ? ' [৳${NumberFormat('#,##0').format(m.proposedRent)}/mo]' : ''}',
                                  style: TextStyle(
                                    color: scheme.onSurface,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ] else if (item.note != null && item.note!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.note!,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    if (item.status == LeaseRequestStatus.ownerApproved) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.greenAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.greenAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.landlordName} approved your lease for ${item.propertyTitle}! Confirm to activate it as your active rental (or decline to choose another).',
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.greenAccent,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () async {
                                      final blockReason = await ref
                                          .read(tenantHistoryProvider.notifier)
                                          .confirmApprovedLease(item.id);
                                      if (!context.mounted) return;
                                      if (blockReason != null) {
                                        showDialog<void>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text(
                                                'One Active Lease Rule'),
                                            content: Text(blockReason),
                                            actions: [
                                              FilledButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text('OK'),
                                              ),
                                            ],
                                          ),
                                        );
                                        return;
                                      }
                                      ScaffoldMessenger.of(context)
                                        ..clearSnackBars()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Lease confirmed & active for ${item.propertyTitle}!',
                                            ),
                                          ),
                                        );
                                    },
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 18,
                                    ),
                                    label: const Text('Confirm Lease'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red),
                                  ),
                                  onPressed: () async {
                                    await ref
                                        .read(tenantHistoryProvider.notifier)
                                        .declineApprovedLease(item.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Lease offer declined.'),
                                      ),
                                    );
                                  },
                                  child: const Text('Decline'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    // NEW UPDATE (Mini Phase 2.1 - Owner Counter-Offer & Accept Action)
                    if (item.status == LeaseRequestStatus.counterOffer &&
                        item.counterOfferNote != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.amberAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.amberAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.counterOfferNote!,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.navy,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () async {
                                  // UPDATED SECTION (Mini Phase 4.1 - Biometric verification on final counter-offer acceptance)
                                  final authed = await ref
                                      .read(biometricServiceProvider)
                                      .authenticateForLeaseSigning(
                                        reason:
                                            'Scan fingerprint to confirm accepting this counter-offer',
                                      );
                                  if (!authed || !context.mounted) return;
                                  final blockReason = await ref
                                      .read(tenantHistoryProvider.notifier)
                                      .acceptCounterOffer(item.id);
                                  if (!context.mounted) return;
                                  if (blockReason != null) {
                                    showDialog<void>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text(
                                            'One Active Lease Rule'),
                                        content: Text(blockReason),
                                        actions: [
                                          FilledButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('OK'),
                                          ),
                                        ],
                                      ),
                                    );
                                    return;
                                  }
                                  ScaffoldMessenger.of(context)
                                    ..clearSnackBars()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Counter-offer accepted for ${item.propertyTitle} (${item.requestedMoveInMonth}).',
                                        ),
                                      ),
                                    );
                                },
                                icon: const Icon(
                                    Icons.check_circle_outline,
                                    size: 18),
                                label: const Text('Accept Counter-Offer'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _openMessagesSheet(context, ref, item),
                        icon: const Icon(
                          Icons.forum_outlined,
                          size: 16,
                        ),
                        label: Text('Messages (${item.messages.length})'),
                      ),
                    ),
                    if (item.canCancel) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _openReplyDialog(context, ref, item),
                              icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 16),
                              label: const Text('Reply / Negotiate'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                              ),
                              onPressed: () =>
                                  _confirmCancel(context, ref, item),
                              icon: const Icon(Icons.close_rounded, size: 18),
                              label: const Text('Cancel Request'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _requestStatusBadge(RequestedLeaseItem item) {
    final isNegDeclined = item.status == LeaseRequestStatus.rejected &&
        (item.messages.any((m) => m.proposedRent != null) ||
            (item.note?.toLowerCase().contains('negotiat') ?? false) ||
            (item.note?.toLowerCase().contains('proposed') ?? false));
    final (label, color) = switch (item.status) {
      LeaseRequestStatus.pending => ('Pending', Colors.orange),
      LeaseRequestStatus.negotiating => ('Negotiating', AppColors.lightBlue),
      // NEW UPDATE (Mini Phase 2.1 - Counter-Offer badge)
      LeaseRequestStatus.counterOffer => ('Counter-Offer', AppColors.amberAccent),
      LeaseRequestStatus.ownerApproved => (
          'Owner Approved — Confirm',
          AppColors.greenAccent
        ),
      LeaseRequestStatus.cancelled => ('Cancelled', Colors.grey),
      LeaseRequestStatus.approved => ('Approved', AppColors.greenAccent),
      LeaseRequestStatus.completed => ('Completed', AppColors.navy),
      LeaseRequestStatus.rejected => (
          isNegDeclined ? 'Negotiation Declined' : 'Application Declined',
          Colors.red
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}

// NEW UPDATE (Mini Phase 4.1 - StatefulWidget owns & safely disposes reply controllers)
class _NegotiationReplyDialog extends StatefulWidget {
  final String landlordName;
  final bool initialSharePhone;

  const _NegotiationReplyDialog({
    required this.landlordName,
    required this.initialSharePhone,
  });

  @override
  State<_NegotiationReplyDialog> createState() =>
      _NegotiationReplyDialogState();
}

class _NegotiationReplyDialogState extends State<_NegotiationReplyDialog> {
  final _msgCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  late bool _sharePhone = widget.initialSharePhone;
  String? _errorText;

  @override
  void dispose() {
    _msgCtrl.dispose();
    _rentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reply in Negotiation Thread'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Message ${widget.landlordName} directly here while keeping your phone private unless opted in.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rentCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Proposed Rent (BDT, optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _msgCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Message to Owner',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _sharePhone,
              onChanged: (v) => setState(() => _sharePhone = v ?? false),
              title: const Text(
                'Share my phone number before approval',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () {
            final msg = _msgCtrl.text.trim();
            if (msg.isEmpty) {
              setState(() => _errorText = 'Please enter a message.');
              return;
            }
            Navigator.pop(
              context,
              (
                message: msg,
                proposedRent: int.tryParse(_rentCtrl.text.trim()),
                sharePhone: _sharePhone,
              ),
            );
          },
          child: const Text('Send Reply'),
        ),
      ],
    );
  }
}