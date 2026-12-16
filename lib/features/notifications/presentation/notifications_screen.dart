import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/demo_account.dart';
import '../../../core/models/auth_models.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/widgets/empty_view.dart';
import '../../auth/providers/auth_providers.dart';
import '../../owner/leases/providers/owner_leases_providers.dart';

// TODO(Phase 4 - Member 4): Back with real-time Firestore notifications stream
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    final isDemo = isDemoAccount(user?.email);
    final isOwner = user?.accountType == AccountType.propertyOwner;

    final demoItems = isOwner
        ? [
            (
              title: 'Lease Edit Requested',
              body:
                  'Farhan Ahmed proposed ৳ 28,000/mo for Palm Residency Flat 1C.',
              time: 'Just now',
              route: AppRoutes.ownerLeases,
              leasesTab: 1,
            ),
            (
              title: 'Payment Proof Received',
              body:
                  'Samira Khan uploaded ৳ 38,000 bKash slip for Green View Residency Flat 2B.',
              time: '2h ago',
              route: AppRoutes.ownerPayments,
              leasesTab: 0,
            ),
          ]
        : [
            (
              title: 'Rent Due Reminder',
              body:
                  'Monthly rent of ৳ 75,000 + ৳ 8,000 service charge is due soon.',
              time: '1h ago',
              route: AppRoutes.payments,
              leasesTab: 0,
            ),
            (
              title: 'Lease Agreement Ready',
              body: 'Review and confirm your Skyline Terrace Apt 5C terms.',
              time: 'Yesterday',
              route: AppRoutes.leaseReview,
              leasesTab: 0,
            ),
          ];

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: !isDemo
          ? const EmptyView(
              icon: Icons.notifications_none_outlined,
              message:
                  'No notifications yet. Application, lease, and payment alerts will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: demoItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final item = demoItems[i];
                return Card(
                  child: ListTile(
                    onTap: () {
                      if (item.route == AppRoutes.ownerLeases) {
                        ref.read(ownerLeasesTabProvider.notifier).state =
                            item.leasesTab;
                      }
                      context.go(item.route);
                    },
                    leading: const CircleAvatar(
                      child: Icon(Icons.notifications_active_outlined),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(item.body),
                    trailing: Text(
                      item.time,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
