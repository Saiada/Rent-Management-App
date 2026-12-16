import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routing/app_router.dart';

import '../../../../core/models/browse_properties_models.dart';
import '../../../../core/models/owner_models.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../history/providers/tenant_history_providers.dart';
import '../providers/browse_providers.dart';

class BrowsePropertiesScreen extends ConsumerStatefulWidget {
  const BrowsePropertiesScreen({super.key});

  @override
  ConsumerState<BrowsePropertiesScreen> createState() =>
      _BrowsePropertiesScreenState();
}

class _BrowsePropertiesScreenState
    extends ConsumerState<BrowsePropertiesScreen> {
  final _searchController = TextEditingController();

  // UPDATED SECTION (Sync Search Controller With Provider State)
  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(browseSearchQueryProvider);
  }

  String _taka(num amount) => '৳${NumberFormat('#,##0').format(amount)}';

  Future<void> _openLeaseLinkDialog() async {
    final ctrl = TextEditingController();
    final token = await showDialog<String>(
      context: context,
      builder: (ctx) {
        String? errorText;
        return StatefulBuilder(
          builder: (ctx, setModalState) => AlertDialog(
            title: const Text('Open Lease Link'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paste the shareable lease invite link or token shared by the property owner.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Lease Link or Code',
                    hintText: 'Paste rentley://lease/... or link code',
                    errorText: errorText,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
                onPressed: () {
                  var raw = ctrl.text.trim();
                  if (raw.toLowerCase().startsWith('rentley://lease/')) {
                    raw = raw.substring('rentley://lease/'.length);
                  } else if (raw.contains('/lease/')) {
                    raw = raw.split('/lease/').last;
                  }
                  raw = raw
                      .replaceAll(RegExp(r'^/+'), '')
                      .split('?')
                      .first
                      .trim();
                  if (raw.isEmpty) {
                    setModalState(
                        () => errorText = 'Enter a valid lease link or token.');
                    return;
                  }
                  Navigator.pop(ctx, raw);
                },
                child: const Text('Open Lease'),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
    if (token == null || token.isEmpty || !mounted) return;
    context.push(AppRoutes.leaseLink(token));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(browsePropertiesProvider);

    return Scaffold(
      // UPDATED SECTION (Dark Mode Support)
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: state.when(
          loading: () => const LoadingView(),
          error: (err, _) => ErrorView(
            message: err.toString(),
            onRetry: () =>
                ref.read(browsePropertiesProvider.notifier).refresh(),
          ),
          data: (properties) => _buildContent(properties),
        ),
      ),
    );
  }

  Widget _buildContent(List<PropertyListing> properties) {
    final searchQuery = ref.watch(browseSearchQueryProvider);
    final activeArea = ref.watch(browseAreaFilterProvider);

    // Digits-only NID detection: typing a 17-digit NID switches the
    // search into owner-lookup mode.
    final digits = searchQuery.replaceAll(RegExp(r'\D'), '');
    final ownerResults = ref.watch(ownerSearchProvider(digits));

    final areas = <String>['All'];
    final areaCounts = <String, int>{'All': properties.length};
    for (final p in properties) {
      if (!areas.contains(p.area)) areas.add(p.area);
      areaCounts[p.area] = (areaCounts[p.area] ?? 0) + 1;
    }

    final filtered = properties.where((p) {
      final matchesArea = activeArea == 'All' || p.area == activeArea;
      final q = searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          p.address.toLowerCase().contains(q) ||
          p.area.toLowerCase().contains(q) ||
          p.title.toLowerCase().contains(q);
      return matchesArea && matchesSearch;
    }).toList();

    return RefreshIndicator(
      color: AppColors.navy,
      onRefresh: () =>
          ref.read(browsePropertiesProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _SearchBar(controller: _searchController),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _openLeaseLinkDialog,
              icon: const Icon(Icons.link_rounded, size: 18),
              label: const Text('Open Lease Link'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                side: BorderSide(color: AppColors.navy.withValues(alpha: 0.25)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _AreaFilterChips(areas: areas, counts: areaCounts),
          if (digits.length == 17) ...[
            const SizedBox(height: 20),
            const _OwnerSectionHeader(),
            const SizedBox(height: 12),
            ownerResults.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) => const Text(
                'Owner lookup failed. Please try again.',
                style: TextStyle(color: AppColors.mutedText),
              ),
              data: (owners) => owners.isEmpty
                  ? const Text(
                      'No owner found with this NID number.',
                      style: TextStyle(color: AppColors.mutedText),
                    )
                  : Column(
                      children: [
                        for (final o in owners)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _OwnerResultCard(owner: o),
                          ),
                      ],
                    ),
            ),
          ],
          const SizedBox(height: 20),
          const _SectionHeader(),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Text(
                'No properties match your search.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedText),
              ),
            )
          else
            for (final property in filtered)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _PropertyCard(
                  property: property,
                  taka: _taka,
                ),
              ),
        ],
      ),
    );
  }
}

class _OwnerSectionHeader extends StatelessWidget {
  const _OwnerSectionHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.verified_user_outlined, color: AppColors.navy),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Owners matching this NID',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy),
          ),
        ),
      ],
    );
  }
}

class _OwnerResultCard extends StatelessWidget {
  final OwnerSummary owner;
  const _OwnerResultCard({required this.owner});

  String get _maskedNid {
    final n = owner.nidNumber;
    if (n.length < 8) return n;
    return '${n.substring(0, 4)}•••••••${n.substring(n.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.go(AppRoutes.ownerProfile(owner.id)),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lightBlue.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.navy,
              child: Text(
                owner.name
                    .split(' ')
                    .map((p) => p[0])
                    .take(2)
                    .join()
                    .toUpperCase(),
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(owner.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.navy)),
                  Text(
                    'NID-verified owner • ${owner.area} • NID $_maskedNid',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 12),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: Colors.amber, size: 15),
                      Expanded(
                        child: Text(
                          ' ${owner.rating} (${owner.reviewCount} reviews) • ${owner.propertyCount} properties',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.navy),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends ConsumerWidget {
  final TextEditingController controller;
  const _SearchBar({required this.controller});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchQuery = ref.watch(browseSearchQueryProvider);

    return TextField(
      controller: controller,
      onChanged: (value) =>
          ref.read(browseSearchQueryProvider.notifier).state = value,
      keyboardType: TextInputType.text,
      decoration: InputDecoration(
        hintText: 'Search by area (Gulshan, Banani) or owner NID number',
        hintStyle: const TextStyle(color: AppColors.mutedText, fontSize: 13),
        prefixIcon: const Icon(Icons.search, color: AppColors.mutedText),
        suffixIcon: searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: AppColors.navy),
                onPressed: () {
                  controller.clear();
                  ref.read(browseSearchQueryProvider.notifier).state = '';
                },
              )
            : const Icon(Icons.tune, color: AppColors.navy),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _AreaFilterChips extends ConsumerWidget {
  final List<String> areas;
  final Map<String, int> counts;
  const _AreaFilterChips({required this.areas, required this.counts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeArea = ref.watch(browseAreaFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final area in areas)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${area == 'All' ? 'All' : area} (${counts[area]})'),
                selected: activeArea == area,
                onSelected: (_) =>
                    ref.read(browseAreaFilterProvider.notifier).state = area,
                selectedColor: AppColors.navy,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: activeArea == area ? Colors.white : AppColors.navy,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                showCheckmark: false,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Verified Vacant Properties',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy),
              ),
              SizedBox(height: 4),
              Text(
                'Listed directly by NID-verified property owners',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    TextStyle(color: AppColors.mutedText, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.lightBlue.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'DHAKA\nLIVE',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.lightBlue,
              fontWeight: FontWeight.bold,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }
}

class _PropertyCard extends ConsumerWidget {
  final PropertyListing property;
  final String Function(num) taka;
  const _PropertyCard({required this.property, required this.taka});

  (String, Color) get _statusStyle {
    if (property.isOccupied) {
      return ('● On an Active Lease', Colors.orange.shade800);
    }
    switch (property.status) {
      case PropertyStatus.readyForLease:
        return ('● Ready for Move-in', AppColors.greenAccent);
      case PropertyStatus.instantLease:
        return ('⚡ Instant Lease Available', AppColors.lightBlue);
      case PropertyStatus.newListing:
        return ('‹ New Listing', AppColors.lightBlue);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(browseFavoritesProvider);
    final isFavorite = favorites.contains(property.id);
    final activeLeasePropertyId =
        ref.watch(tenantHistoryProvider).valueOrNull?.activeLease?.propertyId ??
            '';
    final isMyActiveLease =
        activeLeasePropertyId.isNotEmpty && activeLeasePropertyId == property.id;
    final (statusLabel, statusColor) = isMyActiveLease
        ? ('● On Your Active Lease', AppColors.navy)
        : _statusStyle;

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
          Stack(
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: Container(
                  height: 180,
                  width: double.infinity,
                  color: AppColors.lightBlue.withOpacity(0.15),
                  child: property.photoUrl.isEmpty
                      ? const Icon(Icons.apartment_rounded,
                          color: AppColors.navy, size: 48)
                      : null,
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: (isMyActiveLease || property.isOccupied)
                          ? statusColor
                          : AppColors.navy,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white,
                  child: IconButton(
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: isFavorite ? Colors.red : AppColors.navy,
                    ),
                    onPressed: () async {
                      final added = await ref
                          .read(wishlistProvider.notifier)
                          .toggle(property.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 2),
                            content: Text(
                              added
                                  ? 'Saved ${property.title} to your wishlist.'
                                  : 'Removed ${property.title} from wishlist.',
                            ),
                          ),
                        );
                    },
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: AppColors.lightBlue),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        property.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.mutedText, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  property.fullTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy),
                ),
                const SizedBox(height: 6),
                Text(
                  '${property.beds} Bed  •  ${property.baths} Bath  •  '
                  '${NumberFormat('#,##0').format(property.sqft)} sqft  •  '
                  '${property.extraSpec}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.mutedText, fontSize: 13),
                ),
                if (isMyActiveLease) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Your Active Lease • Currently residing here',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else if (property.isOccupied &&
                    property.contractInfo.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${property.contractInfo} • Applications closed until available',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.orange.shade800,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.pageBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_outlined,
                          size: 18, color: AppColors.greenAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          property.landlordName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.navy,
                              fontSize: 13),
                        ),
                      ),
                      const Icon(Icons.star_rounded,
                          color: Colors.amber, size: 16),
                      Text(
                        ' ${property.landlordRating} (NID Verified)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style:
                        const TextStyle(color: AppColors.navy),
                    children: [
                      TextSpan(
                        text: taka(property.monthlyRent),
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(
                        text: ' / month',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  property.rentNote,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.mutedText, fontSize: 12),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: ValueKey('view_property_${property.id}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () => context.go(AppRoutes.propertyDetail(property.id)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                            isMyActiveLease
                                ? 'View Your Active Lease'
                                : property.isOccupied
                                    ? 'View Details & Wishlist'
                                    : 'View Property & Apply',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}