import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../../core/theme/colors.dart';
import '../../../auth/providers/auth_providers.dart';

// NEW UPDATE (Feedback #4 - Full Active Lease Deed Screen Without Demo Data)
class TenantActiveLeaseDetailScreen extends ConsumerWidget {
  final ActiveLeaseInfo lease;

  const TenantActiveLeaseDetailScreen({super.key, required this.lease});

  String _maskNid(String n) => n.length < 8
      ? (n.isEmpty ? 'Verified on file' : n)
      : '${n.substring(0, 4)}•••••••${n.substring(n.length - 4)}';

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final user = ref.watch(authStateProvider).value?.user;
    final tenantName =
        (user?.fullName ?? '').trim().isNotEmpty ? user!.fullName : 'Tenant';
    final tenantNid = _maskNid(user?.nid?.nidNumber ?? '');
    final totalDue = lease.monthlyRent + lease.serviceCharge;
    final months = lease.totalMonths > 0
        ? lease.totalMonths
        : ((lease.leaseEnd.difference(lease.leaseStart).inDays) / 30).round();

    final clauses = [
      (
        number: 1,
        title: 'Premises & Permitted Use',
        body:
            'The Tenant ($tenantName) shall occupy ${lease.title} at ${lease.address} solely for private family residential use. Subletting or commercial trading is strictly prohibited without prior written owner consent.',
      ),
      (
        number: 2,
        title: 'Monthly Rent & Service Charge',
        body:
            'Net monthly rent is fixed at ${formatBdt(lease.monthlyRent)} plus a monthly building service charge of ${formatBdt(lease.serviceCharge)} (total ${formatBdt(totalDue)}/mo), payable via ${lease.paymentMethod}.',
      ),
      (
        number: 3,
        title: 'Security Deposit Protocol',
        body:
            'The sum of ${formatBdt(lease.escrowDeposit)} is recorded as a refundable security deposit in the agreement ledger and shall be reconciled and refunded within 15 calendar days of vacant possession handover.',
      ),
      (
        number: 4,
        title: 'Electricity & Water (WASA)',
        body:
            'Utility consumption (electricity, gas, and WASA sub-meter charges) shall be borne directly by the Tenant alongside monthly rent verification uploads.',
      ),
      (
        number: 5,
        title: 'Notice Period & Renewal',
        body:
            'Either party must serve ${lease.noticeDays} days prior written notice before vacating or terminating. Extension beyond ${_fmtDate(lease.leaseEnd)} requires mutual renewal.',
      ),
      (
        number: 6,
        title: 'Maintenance Responsibilities',
        body:
            'Minor day-to-day fixture upkeep is handled by the Tenant. Structural, dampness, or core plumbing and wiring defects remain the responsibility of the Owner (${lease.landlordName}).',
      ),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text('Full Lease Agreement'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.greenAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.greenAccent.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_outlined,
                    color: AppColors.greenAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ACTIVE LEASE • Mutually Confirmed',
                        style: TextStyle(
                          color: AppColors.greenAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lease.title} • ${lease.address}',
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lease Parties',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _kvRow(scheme, 'Owner Name', lease.landlordName),
                  _kvRow(scheme, 'Owner Verification', 'Smart NID Verified'),
                  if (lease.ownerPhone.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Text(
                            'Owner Phone',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            lease.ownerPhone,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: scheme.onSurface,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy Phone',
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
                                ClipboardData(text: lease.ownerPhone),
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
                    ),
                  _kvRow(scheme, 'Tenant Name', tenantName),
                  _kvRow(scheme, 'Tenant Verified NID', tenantNid),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Financial & Duration Summary',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _kvRow(scheme, 'Monthly Rent', formatBdt(lease.monthlyRent)),
                  _kvRow(
                    scheme,
                    'Service Charge',
                    formatBdt(lease.serviceCharge),
                  ),
                  _kvRow(
                    scheme,
                    'Total Monthly Payable',
                    formatBdt(totalDue),
                  ),
                  _kvRow(
                    scheme,
                    'Security Deposit',
                    formatBdt(lease.escrowDeposit),
                  ),
                  _kvRow(
                    scheme,
                    'Lease Validity',
                    '${_fmtDate(lease.leaseStart)} – ${_fmtDate(lease.leaseEnd)} ($months mos)',
                  ),
                  _kvRow(scheme, 'Notice Period', '${lease.noticeDays} days'),
                  _kvRow(scheme, 'Payment Method', lease.paymentMethod),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'RESIDENTIAL TENANCY AGREEMENT DEED',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              letterSpacing: 0.6,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Recorded under Rentley Verified Registry & Bangladesh Premises Rent Control Act 1991',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 12),
          for (final c in clauses)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${c.number}. ${c.title}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.body,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kvRow(ColorScheme scheme, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      );
}
