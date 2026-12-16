import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/property_detail_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/responsive.dart';
// NEW UPDATE (Feedback #3 - Per-property Lease Review Target)
import '../../browse_properties/providers/browse_providers.dart';
import '../../history/providers/tenant_history_providers.dart';
import '../../lease_review/providers/lease_review_providers.dart';
import '../providers/property_detail_providers.dart';

class PropertyDetailScreen extends ConsumerWidget {
  final String propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  String _taka(num amount) => '৳${NumberFormat('#,##0').format(amount)}';

  IconData _specIcon(SpecIcon icon) => switch (icon) {
        SpecIcon.bed => Icons.bed_outlined,
        SpecIcon.bath => Icons.bathtub_outlined,
        SpecIcon.space => Icons.square_foot_outlined,
        SpecIcon.elevation => Icons.elevator_outlined,
      };

  IconData _amenityIcon(AmenityIcon icon) => switch (icon) {
        AmenityIcon.generator => Icons.electric_bolt_outlined,
        AmenityIcon.parking => Icons.local_parking_outlined,
        AmenityIcon.guard => Icons.videocam_outlined,
        AmenityIcon.lift => Icons.elevator_outlined,
        AmenityIcon.intercom => Icons.phone_in_talk_outlined,
        AmenityIcon.balcony => Icons.balcony_outlined,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(propertyDetailProvider(propertyId));
    final wishlist = ref.watch(wishlistProvider);
    final activeLeasePropertyId =
        ref.watch(tenantHistoryProvider).valueOrNull?.activeLease?.propertyId ??
            '';

    Future<void> toggleWishlist(String id, String title) async {
      final added = await ref.read(wishlistProvider.notifier).toggle(id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(
              added
                  ? 'Saved $title to your wishlist.'
                  : 'Removed $title from wishlist.',
            ),
          ),
        );
    }

    // UPDATED SECTION (Dark Mode Support)
    final scheme = Theme.of(context).colorScheme;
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
        title: Text(
          'Property Detail',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
        actions: [
          state.maybeWhen(
            data: (detail) {
              final isFav = wishlist.contains(detail.id);
              return IconButton(
                tooltip: isFav ? 'Remove from Wishlist' : 'Save to Wishlist',
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.red : AppColors.navy,
                ),
                onPressed: () => toggleWishlist(detail.id, detail.title),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      bottomNavigationBar: state.maybeWhen(
        data: (detail) {
          final isMyActiveLease = activeLeasePropertyId.isNotEmpty &&
              activeLeasePropertyId == detail.id;
          final isWishlisted = wishlist.contains(detail.id);
          return _BottomApplyBar(
            rentLabel: '${_taka(detail.monthlyRent)} /mo',
            isOccupied: detail.isOccupied,
            isMyActiveLease: isMyActiveLease,
            isWishlisted: isWishlisted,
            onToggleWishlist: () => toggleWishlist(detail.id, detail.title),
            onApply: () {
              ref.read(activeLeaseTargetProvider.notifier).state = (
                propertyId: detail.id,
                propertyTitle: detail.title,
                zoneLabel: detail.address,
                landlordName: detail.landlord.name,
                // UPDATED SECTION (Mini Phase 3.2 - Pass Real Owner ID to Lease Review)
                ownerId: detail.ownerId,
                monthlyRent: detail.monthlyRent.round(),
                securityDeposit: detail.advanceDeposit.round(),
              );
              ref.read(negotiationStatusProvider.notifier).state =
                  NegotiationStatus.none;
              ref.read(negotiationRequestProvider.notifier).state = null;
              context.go(AppRoutes.leaseReview);
            },
          );
        },
        orElse: () => const SizedBox.shrink(),
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.invalidate(propertyDetailProvider(propertyId)),
        ),
        data: (detail) {
          final isMyActiveLease = activeLeasePropertyId.isNotEmpty &&
              activeLeasePropertyId == detail.id;
          final isWishlisted = wishlist.contains(detail.id);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _PhotoSection(photoCount: detail.photoCount),
              if (isMyActiveLease) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.navy.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.navy.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_outlined, color: AppColors.navy),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'On Your Active Lease — You are currently residing in this property under an active lease.',
                          style: TextStyle(
                            color: AppColors.navy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (detail.isOccupied) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_clock_outlined,
                          color: Colors.orange.shade800),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${detail.contractInfo.isNotEmpty ? detail.contractInfo : 'On an Active Lease'} — Applications are closed while this lease is active. Save to your wishlist to track when it becomes vacant.',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _HeaderSection(
                detail: detail,
                taka: _taka,
                isMyActiveLease: isMyActiveLease,
              ),
              const SizedBox(height: 24),
              _SpecsSection(
                specs: detail.specs,
                iconFor: _specIcon,
                wide: Responsive.isWide(context),
              ),
              const SizedBox(height: 16),
              _LandlordSection(landlord: detail.landlord),
              const SizedBox(height: 16),
              _LedgerSection(
                detail: detail,
                taka: _taka,
                isMyActiveLease: isMyActiveLease,
                isWishlisted: isWishlisted,
                onToggleWishlist: () => toggleWishlist(detail.id, detail.title),
                onReviewLease: () {
                  ref.read(activeLeaseTargetProvider.notifier).state = (
                    propertyId: detail.id,
                    propertyTitle: detail.title,
                    zoneLabel: detail.address,
                    landlordName: detail.landlord.name,
                    ownerId: detail.ownerId,
                    monthlyRent: detail.monthlyRent.round(),
                    securityDeposit: detail.advanceDeposit.round(),
                  );
                  ref.read(negotiationStatusProvider.notifier).state =
                      NegotiationStatus.none;
                  ref.read(negotiationRequestProvider.notifier).state = null;
                  context.go(AppRoutes.leaseReview);
                },
              ),
              const SizedBox(height: 16),
              _AmenitiesSection(
                amenities: detail.amenities,
                iconFor: _amenityIcon,
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _PhotoSection extends StatefulWidget {
  final int photoCount;
  const _PhotoSection({required this.photoCount});

  @override
  State<_PhotoSection> createState() => _PhotoSectionState();
}

class _PhotoSectionState extends State<_PhotoSection> {
  final _controller = PageController();
  int _current = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: Stack(
          children: [
            // Swipeable photos — swipes left/right to move between photos.
            // Replace the placeholder container with CachedNetworkImage
            // when Firebase Storage photos land (same spot as before).
            PageView.builder(
              controller: _controller,
              itemCount: widget.photoCount,
              onPageChanged: (i) => setState(() => _current = i),
              itemBuilder: (context, index) => Container(
                color: AppColors.lightBlue.withOpacity(0.15),
                child: const Center(
                  child: Icon(Icons.apartment_rounded,
                      color: AppColors.navy, size: 56),
                ),
              ),
            ),
            // Dot indicator — no arrows, just position awareness.
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < widget.photoCount; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: _current == i ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _current == i
                            ? AppColors.navy
                            : Colors.white,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
            // "1 of 8 Photos" counter
            Positioned(
              bottom: 8,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_current + 1} of ${widget.photoCount} Photos',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  final PropertyDetail detail;
  final String Function(num) taka;
  final bool isMyActiveLease;
  const _HeaderSection({
    required this.detail,
    required this.taka,
    this.isMyActiveLease = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  detail.categoryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (isMyActiveLease)
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.navy.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '● On Your Active Lease',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              )
            else if (detail.isOccupied)
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '● On an Active Lease',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.orange.shade800,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              )
            else if (detail.moveInReady)
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.greenAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '● Ready for Move-in',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppColors.greenAccent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          detail.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.navy),
        ),
        const SizedBox(height: 4),
        Text(
          detail.address, // plain address text — no icon, per design
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 14),
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              style: const TextStyle(color: AppColors.navy),
              children: [
                TextSpan(
                  text: taka(detail.monthlyRent),
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const TextSpan(
                  text: ' / month',
                  style: TextStyle(
                      fontSize: 14, color: AppColors.mutedText),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.lock_outline,
                size: 16, color: AppColors.mutedText),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Advance Deposit: ${taka(detail.advanceDeposit)} ${detail.depositNote}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.mutedText, fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpecsSection extends StatelessWidget {
  final List<PropertySpec> specs;
  final IconData Function(SpecIcon) iconFor;
  final bool wide;
  const _SpecsSection(
      {required this.specs, required this.iconFor, required this.wide});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Key Specifications',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: wide ? 4 : 2, // 2 columns phone, 4 wide
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.4,
          children: [
            for (final spec in specs)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(iconFor(spec.icon),
                          color: AppColors.navy, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            spec.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 12),
                          ),
                          Text(
                            spec.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.bold,
                                fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _LandlordSection extends StatelessWidget {
  final LandlordSummary landlord;
  const _LandlordSection({required this.landlord});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.lightBlue.withOpacity(0.2),
                child: const Icon(Icons.person_rounded,
                    color: AppColors.navy, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      landlord.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _miniChip('NID Verified ✓',
                            AppColors.greenAccent),
                        _miniChip('Top 2% Host', AppColors.lightBlue),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.star_rounded,
                  color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${landlord.rating}  •  ${landlord.endorsements} verified tenant endorsements',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.mutedText, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _landlordStat(
                    landlord.promptLabel, landlord.promptDetail),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _landlordStat(
                    landlord.escrowLabel, landlord.escrowDetail),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _landlordStat(String label, String detail) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: AppColors.greenAccent,
                fontWeight: FontWeight.bold,
                fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: AppColors.mutedText, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _LedgerSection extends StatelessWidget {
  final PropertyDetail detail;
  final String Function(num) taka;
  final bool isMyActiveLease;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  // NEW UPDATE (Feedback #3 - Per-property Lease Review Target)
  final VoidCallback onReviewLease;
  const _LedgerSection({
    required this.detail,
    required this.taka,
    this.isMyActiveLease = false,
    this.isWishlisted = false,
    required this.onToggleWishlist,
    required this.onReviewLease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Financial Ledger Breakdown',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navy)),
          const SizedBox(height: 12),
          for (final row in detail.ledger) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w600,
                            fontSize: 14),
                      ),
                      if (row.subtext != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          row.subtext!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.mutedText, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Text(
                    row.trailing,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: row.highlightTrailing
                          ? AppColors.lightBlue
                          : AppColors.navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          // ── Lease Review entry point / Wishlist when occupied ──
          SizedBox(
            width: double.infinity,
            child: detail.isOccupied && !isMyActiveLease
                ? OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          isWishlisted ? Colors.red : AppColors.navy,
                      side: BorderSide(
                        color: isWishlisted ? Colors.red : AppColors.navy,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: onToggleWishlist,
                    icon: Icon(
                      isWishlisted ? Icons.favorite : Icons.favorite_border,
                    ),
                    label: Text(
                      isWishlisted
                          ? 'Saved in Wishlist'
                          : 'Save to Wishlist (Track Availability)',
                    ),
                  )
                : FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: isMyActiveLease ? null : onReviewLease,
                    icon: Icon(isMyActiveLease
                        ? Icons.verified_outlined
                        : Icons.description_outlined),
                    label: Text(isMyActiveLease
                        ? 'On Your Active Lease'
                        : 'Review & Sign Lease'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AmenitiesSection extends StatelessWidget {
  final List<PropertyAmenity> amenities;
  final IconData Function(AmenityIcon) iconFor;
  const _AmenitiesSection({required this.amenities, required this.iconFor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Verified Property Amenities',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy)),
        const SizedBox(height: 12),
        for (final amenity in amenities)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(iconFor(amenity.icon),
                      color: AppColors.lightBlue, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          amenity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w600,
                              fontSize: 14),
                        ),
                        if (amenity.subtitle != null)
                          Text(
                            amenity.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BottomApplyBar extends StatelessWidget {
  final String rentLabel;
  final bool isOccupied;
  final bool isMyActiveLease;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  // NEW UPDATE (Feedback #3 - Per-property Lease Review Target)
  final VoidCallback onApply;
  const _BottomApplyBar({
    required this.rentLabel,
    this.isOccupied = false,
    this.isMyActiveLease = false,
    this.isWishlisted = false,
    required this.onToggleWishlist,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rent Payable',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.mutedText, fontSize: 12)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      rentLabel,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // UPDATED SECTION (Overflow Guard on Apply Bar + Wishlist when occupied)
            Flexible(
              flex: 2,
              child: (isOccupied && !isMyActiveLease)
                  ? OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor:
                            isWishlisted ? Colors.red : AppColors.navy,
                        side: BorderSide(
                          color: isWishlisted ? Colors.red : AppColors.navy,
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
                      ),
                      onPressed: onToggleWishlist,
                      icon: Icon(
                        isWishlisted ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                      ),
                      label: Text(
                        isWishlisted ? 'Wishlisted' : 'Save to Wishlist',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  : FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
                      ),
                      onPressed: isMyActiveLease ? null : onApply,
                      icon: Icon(
                        isMyActiveLease
                            ? Icons.verified_outlined
                            : Icons.badge_outlined,
                        size: 18,
                      ),
                      label: Text(
                        isMyActiveLease
                            ? 'On Your Active Lease'
                            : 'Apply with Verified NID',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}