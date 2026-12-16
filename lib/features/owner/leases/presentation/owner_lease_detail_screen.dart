import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/theme/colors.dart';
import '../../../auth/providers/auth_providers.dart';

class OwnerLeaseDetailScreen extends ConsumerWidget {
  final OwnerActiveLease lease;

  const OwnerLeaseDetailScreen({super.key, required this.lease});

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final ownerName =
        (ref.watch(authStateProvider).value?.user?.fullName ?? '').trim();
    final ownerDisplay = ownerName.isNotEmpty ? ownerName : 'Verified Owner';
    final totalDue = lease.monthlyRent + lease.serviceCharge;
    final months =
        ((lease.endDate.difference(lease.startDate).inDays) / 30).round();

    final clauses = [
      (
        number: 1,
        title: 'Premises & Permitted Use',
        body:
            'The Tenant (${lease.tenantName}) shall occupy ${lease.propertyTitle} solely for private family residential use. Subletting or commercial trading is strictly prohibited without prior written owner consent.',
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
            'The sum of ${formatBdt(lease.securityDeposit)} is recorded as a refundable security deposit in the agreement ledger and shall be reconciled and refunded within 15 calendar days of vacant possession handover.',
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
            'Either party must serve ${lease.noticeDays} days prior written notice before vacating or terminating. Extension beyond ${_fmtDate(lease.endDate)} requires mutual renewal.',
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
                const Icon(Icons.verified_outlined, color: AppColors.greenAccent),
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
                        '${lease.propertyTitle} • ${lease.address}',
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
                    'Connected Tenant Details',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _kvRow(scheme, 'Tenant Name', lease.tenantName),
                  _kvRow(scheme, 'Occupation', lease.tenantOccupation),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _kvRow(
                          scheme,
                          'Verified NID',
                          lease.tenantNid.trim().isNotEmpty
                              ? lease.tenantNid.trim()
                              : 'Verified via Rentley',
                        ),
                      ),
                      if (lease.tenantNid.trim().isNotEmpty)
                        IconButton(
                          tooltip: 'Copy NID Number',
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          visualDensity: VisualDensity.compact,
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: lease.tenantNid.trim()),
                            );
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Tenant NID number copied.'),
                                ),
                              );
                          },
                        ),
                    ],
                  ),
                  _kvRow(scheme, 'Phone', lease.tenantPhone),
                  _kvRow(scheme, 'Email', lease.tenantEmail),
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
                    'Financial & Schedule Summary',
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
                    'Refundable Deposit',
                    formatBdt(lease.securityDeposit),
                  ),
                  _kvRow(scheme, 'Tenancy Duration', '$months Months'),
                  _kvRow(
                    scheme,
                    'Lease Period',
                    '${_fmtDate(lease.startDate)} – ${_fmtDate(lease.endDate)}',
                  ),
                  _kvRow(scheme, 'Payment Method', lease.paymentMethod),
                  _kvRow(scheme, 'Notice Period', '${lease.noticeDays} days'),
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
                    'RESIDENTIAL TENANCY AGREEMENT DEED',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Under Dhaka Metropolitan Police (DMP) Citizen Verification Registry & Bangladesh Rent Control Act 1991',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  const Divider(height: 22),
                  for (final c in clauses) ...[
                    Text(
                      '${c.number}. ${c.title}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.body,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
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
                    'Digital Signatures',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _signatureTile(
                    scheme,
                    role: 'Owner ($ownerDisplay)',
                    status: 'Signed & Approved • ${_fmtDate(lease.startDate)}',
                  ),
                  const SizedBox(height: 8),
                  _signatureTile(
                    scheme,
                    role: 'Tenant (${lease.tenantName})',
                    status: 'Biometric Confirmed • ${_fmtDate(lease.startDate)}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _kvRow(ColorScheme scheme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signatureTile(
    ColorScheme scheme, {
    required String role,
    required String status,
  }) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle,
          color: AppColors.greenAccent,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                role,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                  fontSize: 13,
                ),
              ),
              Text(
                status,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
