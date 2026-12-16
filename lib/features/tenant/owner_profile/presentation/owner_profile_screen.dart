import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/auth_models.dart';
import '../../../../core/models/owner_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../ratings/presentation/rate_user_sheet.dart';
import '../../../ratings/providers/ratings_providers.dart';
import '../../tenant_dashboard/providers/dashboard_providers.dart';
import '../providers/owner_profile_providers.dart';

class OwnerProfileScreen extends ConsumerWidget {
  final String ownerId;
  const OwnerProfileScreen({super.key, required this.ownerId});

  String _masked(String n) =>
      n.length < 8 ? n : '${n.substring(0, 4)}•••••••${n.substring(n.length - 4)}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ownerProfileProvider(ownerId));
    // UPDATED SECTION (Mutual Ratings & Dark Mode Support)
    final allSubmittedRatings = ref.watch(ratingsListProvider);
    final scheme = Theme.of(context).colorScheme;
    // UPDATED SECTION (Owner NID Visibility After Lease Connection)
    // TODO(Phase 4 - Member 4): Verify via Firestore agreements (tenantId == uid && ownerId == owner.id && status == 'active').
    final activeLease =
        ref.watch(tenantDashboardProvider).valueOrNull?.activeLease;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: scheme.onSurface),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.browse),
        ),
        title: Text('Owner Profile',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(ownerProfileProvider(ownerId)),
        ),
        data: (owner) {
          // NEW UPDATE (Mutual Ratings — Deduplicate Live Reviews & Sync Header Count)
          final extraReviews = allSubmittedRatings
              .where((r) =>
                  r.toUid == owner.id && r.fromRole == AccountType.tenant)
              .map(
                (r) => OwnerReviewItem(
                  authorName: r.fromName.isEmpty ? 'Rentley Tenant' : r.fromName,
                  contextLabel:
                      'Facility Rating: ${r.facilityScore ?? r.score}/5',
                  rating: r.score.toDouble(),
                  text: r.comment,
                  verifiedLabel: 'Verified Tenant Review',
                ),
              )
              .toList();
          final seenKeys = <String>{};
          final mergedReviews = <OwnerReviewItem>[];
          for (final r in [...extraReviews, ...owner.reviews]) {
            final key =
                '${r.authorName.trim().toLowerCase()}|${r.text.trim().toLowerCase()}|${r.rating.toStringAsFixed(1)}';
            if (seenKeys.add(key)) {
              mergedReviews.add(r);
            }
          }
          final effectiveReviewCount =
              mergedReviews.isEmpty ? owner.reviewCount : mergedReviews.length;
          final effectiveRating = mergedReviews.isEmpty
              ? owner.rating
              : double.parse(
                  (mergedReviews.fold<double>(0, (s, r) => s + r.rating) /
                          mergedReviews.length)
                      .toStringAsFixed(2),
                );

          final isConnectedInLease = activeLease != null &&
              activeLease.landlordName.trim().toLowerCase() ==
                  owner.name.trim().toLowerCase();

          return RefreshIndicator(
            color: AppColors.navy,
            onRefresh: () async => ref.invalidate(ownerProfileProvider(ownerId)),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _OwnerHeaderCard(
                  owner: owner,
                  maskedNid: _masked(owner.nidNumber),
                  canViewNid: isConnectedInLease,
                  ratingOverride: effectiveRating,
                  reviewCountOverride: effectiveReviewCount,
                ),
                const SizedBox(height: 12),
                _StatsRow(owner: owner),
                const SizedBox(height: 14),
                // NEW UPDATE (Mutual Ratings — Write Review Button)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => showRateUserSheet(
                      context: context,
                      ref: ref,
                      agreementId: 'agr-${owner.id}',
                      propertyId: owner.properties.isNotEmpty
                          ? owner.properties.first.id
                          : 'prop-001',
                      toUid: owner.id,
                      targetName: owner.name,
                      fromRole: AccountType.tenant,
                    ),
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Write a Review & Rate Owner'),
                  ),
                ),
                const SizedBox(height: 20),
                _PropertiesSection(owner: owner),
                const SizedBox(height: 20),
                _ReviewsSection(ownerName: owner.name, reviews: mergedReviews),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OwnerHeaderCard extends StatelessWidget {
  final OwnerProfileData owner;
  final String maskedNid;
  // UPDATED SECTION (Owner NID Visibility After Lease Connection)
  final bool canViewNid;
  final double? ratingOverride;
  final int? reviewCountOverride;
  const _OwnerHeaderCard({
    required this.owner,
    required this.maskedNid,
    required this.canViewNid,
    this.ratingOverride,
    this.reviewCountOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.navy,
            child: Text(
              owner.name.split(' ').map((p) => p[0]).take(2).join().toUpperCase(),
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20),
            ),
          ),
          const SizedBox(height: 10),
          Text(owner.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy)),
          const SizedBox(height: 4),
          Text(owner.area,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              // UPDATED SECTION (Owner NID Visibility After Lease Connection)
              _chip(
                canViewNid
                    ? 'NID Verified ✓ • $maskedNid'
                    : 'NID Verified ✓ • Visible after lease',
                canViewNid ? AppColors.greenAccent : AppColors.mutedText,
              ),
              _chip('Owner since ${owner.memberSinceLabel}', AppColors.lightBlue),
            ],
          ),
          const SizedBox(height: 10),
          // UPDATED SECTION (Overflow Guard on Rating Row)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
              Text(' ${ratingOverride ?? owner.rating}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy)),
              Flexible(
                child: Text(
                    '  •  ${reviewCountOverride ?? owner.reviewCount} verified tenant reviews',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final OwnerProfileData owner;
  const _StatsRow({required this.owner});

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('${owner.properties.length}', 'Properties'),
      (owner.responseRateLabel, 'Response rate'),
      (owner.memberSinceLabel, 'Member since'),
    ];
    return Row(
      children: [
        for (final (value, label) in stats)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy)),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.mutedText, fontSize: 11)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PropertiesSection extends StatelessWidget {
  final OwnerProfileData owner;
  const _PropertiesSection({required this.owner});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Properties by ${owner.name.split(' ').first}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy)),
        const SizedBox(height: 12),
        for (final p in owner.properties)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => context.go(AppRoutes.propertyDetail(p.id)),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.apartment_rounded,
                          color: AppColors.navy),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.navy)),
                          Text(p.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.mutedText, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text(p.rentLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.lightBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final String ownerName;
  final List<OwnerReviewItem> reviews;
  const _ReviewsSection({required this.ownerName, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Owner Reviews (${reviews.length})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface)),
        const SizedBox(height: 12),
        for (final r in reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor:
                            AppColors.lightBlue.withValues(alpha: 0.2),
                        child: Text(
                          safeInitials(r.authorName),
                          style: TextStyle(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.navy,
                                    fontSize: 14)),
                            Text(r.contextLabel,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 11)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('★ ${r.rating}',
                            style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: const BoxDecoration(
                      border: Border(
                          left: BorderSide(
                              color: AppColors.lightBlue, width: 3)),
                    ),
                    child: Text('"${r.text}"',
                        maxLines: 6,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            color: AppColors.navy,
                            fontSize: 13,
                            height: 1.4)),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.verified_outlined,
                          size: 14, color: AppColors.greenAccent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(r.verifiedLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}