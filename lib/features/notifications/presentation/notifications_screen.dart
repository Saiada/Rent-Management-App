import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/widgets/empty_view.dart';
import '../../owner/leases/providers/owner_leases_providers.dart';
import '../../tenant/history/providers/tenant_history_providers.dart';
import '../providers/notifications_providers.dart';

// UPDATED SECTION (Feedback #4 - Live In-App Notifications Synced with Local Notifications)
// TODO(Phase 4 - Member 4): Back with real-time Firestore notifications stream
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(inAppNotificationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: items.isEmpty
          ? const EmptyView(
              icon: Icons.notifications_none_outlined,
              message:
                  'No notifications yet. Application, lease, and payment alerts will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final item = items[i];
                return Card(
                  child: ListTile(
                    onTap: () {
                      if (item.route == AppRoutes.notifications) return;
                      if (item.route == AppRoutes.ownerLeases) {
                        ref.read(ownerLeasesTabProvider.notifier).state =
                            item.leasesTab;
                      } else if (item.route == AppRoutes.history) {
                        ref.read(tenantHistoryTabProvider.notifier).state =
                            item.historyTab;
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
                      item.displayTimeLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
