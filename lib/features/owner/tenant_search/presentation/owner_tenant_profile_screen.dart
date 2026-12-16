import 'package:flutter/material.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/theme/colors.dart';

class OwnerTenantProfileScreen extends StatelessWidget {
  final TenantSearchResult tenant;

  const OwnerTenantProfileScreen({super.key, required this.tenant});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text('Tenant Trust Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TenantTrustProfileView(tenant: tenant),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class TenantTrustProfileView extends StatelessWidget {
  final TenantSearchResult tenant;

  const TenantTrustProfileView({super.key, required this.tenant});

  String _maskNid(String n) =>
      n.length < 8 ? n : '${n.substring(0, 4)}•••••••${n.substring(n.length - 4)}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.navy,
                      child: Text(
                        safeInitials(tenant.fullName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tenant.fullName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            '${tenant.occupation} • ${tenant.area}',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.greenAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'NID Verified ✓ • ${_maskNid(tenant.nidNumber)}',
                    style: const TextStyle(
                      color: AppColors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Chip(
                      avatar: const Icon(
                        Icons.verified_user,
                        size: 16,
                        color: AppColors.greenAccent,
                      ),
                      label: Text('Trust Score ${tenant.trustScore}/100'),
                    ),
                    Chip(
                      avatar: const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Colors.amber,
                      ),
                      label: Text('${tenant.avgRating} Avg Rating'),
                    ),
                    Chip(
                      label: Text('${tenant.completedLeases} Completed Leases'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tenant.endorsementSummary,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (tenant.completedLeaseRecords.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Completed Leases (${tenant.completedLeaseRecords.length})',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          for (final lease in tenant.completedLeaseRecords)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        AppColors.greenAccent.withValues(alpha: 0.14),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: AppColors.greenAccent,
                    ),
                  ),
                  title: Text(
                    lease.propertyTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Location: ${lease.location}\nOwner: ${lease.ownerName} • ${lease.periodLabel}',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  isThreeLine: true,
                  trailing: lease.depositReturned
                      ? const Icon(
                          Icons.verified_outlined,
                          color: AppColors.greenAccent,
                        )
                      : null,
                ),
              ),
            ),
        ],
        if (tenant.ownerReviews.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Past Owner Reviews (${tenant.ownerReviews.length})',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          for (final rev in tenant.ownerReviews)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rev.ownerName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onSurface,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  rev.propertyContext,
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lightBlue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '★ ${rev.rating.toStringAsFixed(1)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: scheme.onSurface,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"${rev.comment}"',
                        style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: scheme.onSurface,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rev.verifiedLabel,
                        style: const TextStyle(
                          color: AppColors.greenAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
