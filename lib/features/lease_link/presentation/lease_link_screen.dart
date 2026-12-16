import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/demo_account.dart';
import '../../../core/constants/formatters.dart';
import '../../../core/models/auth_models.dart';
import '../../../core/models/owner_workspace_models.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/services/property_firestore_mapper.dart';
import '../../../core/services/runtime_env.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/providers/auth_providers.dart';
import '../../owner/properties/providers/owner_properties_providers.dart';
import '../../owner/properties/providers/owner_properties_repository.dart';
import '../../tenant/lease_review/providers/lease_review_providers.dart';

// UPDATED SECTION (Mini Phase 3.2 - Live Lease Link Resolution & No Self-Rental Guard)
typedef ResolvedLeaseInvite = ({
  OwnerPropertyItem property,
  String ownerId,
  String ownerName,
});

final leaseLinkResolverProvider =
    FutureProvider.family<ResolvedLeaseInvite?, String>((ref, token) async {
  final trimmed = token.trim();
  if (trimmed.isEmpty) return null;

  if (!isFlutterTest && FirebaseBootstrap.isReady) {
    final snap = await FirebaseFirestore.instance
        .collection('properties')
        .where('leaseLinkToken', isEqualTo: trimmed)
        .limit(1)
        .get();
    if (snap.docs.isNotEmpty) {
      final doc = snap.docs.first;
      final data = doc.data();
      return (
        property: propertyFromFirestoreMap(doc.id, data),
        ownerId: data['ownerId'] as String? ?? 'owner-rafiq',
        ownerName: data['ownerName'] as String? ?? 'Verified Owner',
      );
    }
  }

  final sessionProps = ref.read(ownerPropertiesProvider).valueOrNull ?? const [];
  for (final p in sessionProps) {
    if (p.leaseLinkToken == trimmed) {
      final user = ref.read(authStateProvider).value?.user;
      return (
        property: p,
        ownerId: user?.id ?? 'owner-rafiq',
        ownerName: user?.fullName ?? 'Property Owner',
      );
    }
  }

  final demoProps = await MockOwnerPropertiesRepository().getProperties(
    ownerId: 'owner-rafiq',
    ownerEmail: kDemoAccountEmail,
  );
  for (final p in demoProps) {
    if (p.leaseLinkToken == trimmed) {
      return (
        property: p,
        ownerId: 'owner-rafiq',
        ownerName: 'Engr. Rafiqul Islam',
      );
    }
  }
  return null;
});

class LeaseLinkResolverScreen extends ConsumerWidget {
  final String token;

  const LeaseLinkResolverScreen({super.key, required this.token});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    final isOwner = user?.accountType == AccountType.propertyOwner;
    final resolvedState = ref.watch(leaseLinkResolverProvider(token));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lease Link')),
      body: resolvedState.when(
        loading: () => const LoadingView(),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Unable to resolve lease link: $err',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => context.go(
                      isOwner ? AppRoutes.ownerProperties : AppRoutes.browse),
                  child: const Text('Back'),
                ),
              ],
            ),
          ),
        ),
        data: (resolved) {
          final prop = resolved?.property;
          final isSelfOwned =
              user != null && resolved != null && resolved.ownerId == user.id;

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.link_rounded, size: 48, color: scheme.primary),
                      const SizedBox(height: 12),
                      Text(
                        prop != null
                            ? '${prop.title} • ${prop.unitLabel}'
                            : 'Shared Lease Invitation',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      if (prop != null) ...[
                        Text(
                          '${prop.address}\nHost: ${resolved!.ownerName} • ${formatBdt(prop.monthlyRent)}/mo',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Chip(
                          label: Text(
                            isSelfOwned
                                ? 'Your Property Listing'
                                : prop.occupied
                                    ? 'Currently Occupied'
                                    : 'Vacant • Ready to Review',
                          ),
                        ),
                      ] else
                        Text(
                          'Invite token: $token\n\nThis invitation could not be matched to an active listing.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.navy,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            if (isOwner || isSelfOwned) {
                              context.go(AppRoutes.ownerProperties);
                              return;
                            }
                            if (prop == null || prop.occupied) {
                              context.go(AppRoutes.browse);
                              return;
                            }
                            ref.read(activeLeaseTargetProvider.notifier).state =
                                (
                              propertyId: prop.id,
                              propertyTitle:
                                  '${prop.title} • ${prop.unitLabel}',
                              zoneLabel: prop.address,
                              landlordName: resolved!.ownerName,
                              ownerId: resolved.ownerId,
                              monthlyRent: prop.monthlyRent,
                              securityDeposit: prop.securityDeposit,
                            );
                            ref.read(negotiationStatusProvider.notifier).state =
                                NegotiationStatus.none;
                            ref
                                .read(negotiationRequestProvider.notifier)
                                .state = null;
                            context.go(AppRoutes.leaseReview);
                          },
                          child: Text(
                            (isOwner || isSelfOwned)
                                ? 'Back to My Properties'
                                : (prop == null || prop.occupied)
                                    ? 'Browse Available Properties'
                                    : 'Review Lease Terms',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
