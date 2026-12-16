import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../widgets/owner_app_bar.dart';
import '../providers/owner_properties_providers.dart';

class OwnerPropertiesScreen extends ConsumerStatefulWidget {
  const OwnerPropertiesScreen({super.key});

  @override
  ConsumerState<OwnerPropertiesScreen> createState() =>
      _OwnerPropertiesScreenState();
}

class _OwnerPropertiesScreenState extends ConsumerState<OwnerPropertiesScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = ref.read(ownerPropertySearchProvider);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _shareLeaseLink(OwnerPropertyItem property) async {
    Clipboard.setData(ClipboardData(text: property.leaseDeepLink))
        .catchError((_) {});
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Share Lease Link • ${property.unitLabel}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share this direct invite link with a tenant so they can review ${property.title} and apply:',
            ),
            const SizedBox(height: 12),
            Text(
              property.leaseDeepLink,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Copied to clipboard.',
              style: TextStyle(color: AppColors.greenAccent, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
            onPressed: () {
              Navigator.pop(ctx);
              context.push(AppRoutes.leaseLink(property.leaseLinkToken));
            },
            child: const Text('Preview Link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerPropertiesProvider);
    final filter = ref.watch(ownerPropertyFilterProvider);
    final query = ref.watch(ownerPropertySearchProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: OwnerAppBar(
        title: 'My Properties',
        extraActions: [
          IconButton(
            tooltip: 'Add Property',
            icon: Icon(Icons.add_circle_outline, color: scheme.primary),
            onPressed: () => context.push(AppRoutes.ownerAddProperty),
          ),
        ],
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.read(ownerPropertiesProvider.notifier).refresh(),
        ),
        data: (properties) {
          final occupiedCount = properties.where((p) => p.occupied).length;
          final vacantCount = properties.length - occupiedCount;

          final q = query.trim().toLowerCase();
          final filtered = properties.where((p) {
            final matchesFilter = filter == 'All' ||
                (filter == 'Occupied' && p.occupied) ||
                (filter == 'Vacant' && !p.occupied);
            final matchesQuery = q.isEmpty ||
                p.title.toLowerCase().contains(q) ||
                p.unitLabel.toLowerCase().contains(q) ||
                p.address.toLowerCase().contains(q) ||
                (p.tenantName ?? '').toLowerCase().contains(q);
            return matchesFilter && matchesQuery;
          }).toList();

          return RefreshIndicator(
            color: AppColors.navy,
            onRefresh: () =>
                ref.read(ownerPropertiesProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => ref
                            .read(ownerPropertySearchProvider.notifier)
                            .state = v,
                        decoration: InputDecoration(
                          hintText: 'Search property, flat, or tenant',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: query.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    ref
                                        .read(ownerPropertySearchProvider
                                            .notifier)
                                        .state = '';
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: scheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      onPressed: () =>
                          context.push(AppRoutes.ownerAddProperty),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in [
                        ('All', properties.length),
                        ('Occupied', occupiedCount),
                        ('Vacant', vacantCount),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${entry.$1} (${entry.$2})'),
                            selected: filter == entry.$1,
                            onSelected: (_) => ref
                                .read(ownerPropertyFilterProvider.notifier)
                                .state = entry.$1,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (properties.isEmpty) ...[
                  const EmptyView(
                    icon: Icons.apartment_rounded,
                    message:
                        'You have not listed any properties yet. Add your first apartment to start receiving applications.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => context.push(AppRoutes.ownerAddProperty),
                    icon: const Icon(Icons.add_home_work_outlined),
                    label: const Text('Add Property'),
                  ),
                ] else if (filtered.isEmpty)
                  const EmptyView(
                    message: 'No properties match your current filter or search.',
                  )
                else
                  for (final p in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _PropertyCard(
                        property: p,
                        onShareLink: () => _shareLeaseLink(p),
                        onManageLease: () =>
                            context.go(AppRoutes.ownerLeases),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PropertyCard extends StatelessWidget {
  final OwnerPropertyItem property;
  final VoidCallback onShareLink;
  final VoidCallback onManageLease;

  const _PropertyCard({
    required this.property,
    required this.onShareLink,
    required this.onManageLease,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badgeColor =
        property.occupied ? AppColors.greenAccent : AppColors.amberAccent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        '${property.title} • ${property.unitLabel}',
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
                        property.address,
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    property.occupied ? 'Occupied' : 'Vacant',
                    style: TextStyle(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  '${formatBdt(property.monthlyRent)}/mo',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: scheme.primary,
                    fontSize: 15,
                  ),
                ),
                Text(
                  '${property.bedrooms} Bed • ${property.bathrooms} Bath • ${property.sqft} sqft',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (property.occupied && property.tenantName != null)
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Tenant: ${property.tenantName} • ${property.statusNote}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onManageLease,
                    child: const Text('Leases'),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Available for rent • Lease link ready',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onShareLink,
                    icon: const Icon(Icons.link_rounded, size: 16),
                    label: const Text('Share Lease Link'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
