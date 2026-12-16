import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/auth_models.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/colors.dart';
import '../../auth/providers/auth_providers.dart';

// TODO(Phase 4 - Member 4): Resolve token from Firestore properties/agreements
class LeaseLinkResolverScreen extends ConsumerWidget {
  final String token;

  const LeaseLinkResolverScreen({super.key, required this.token});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    final isOwner = user?.accountType == AccountType.propertyOwner;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lease Link')),
      body: Center(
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
                    'Shared Lease Invitation',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Invite token: $token\n\nTenants can open this link directly to review the property and submit an application or negotiation request.',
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
                        if (isOwner) {
                          context.go(AppRoutes.ownerProperties);
                        } else {
                          context.go(AppRoutes.leaseReview);
                        }
                      },
                      child: Text(
                        isOwner ? 'Back to My Properties' : 'Review Lease Terms',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
