import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/demo_account.dart';
import '../../../core/constants/formatters.dart';
import '../../../core/models/auth_models.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/empty_view.dart';
import '../../auth/providers/auth_providers.dart';
import '../../ratings/presentation/rate_user_sheet.dart';
import '../../ratings/providers/ratings_providers.dart';

/// Phase 1 foundation scaffold for Owner & Shared screens.
/// Member 1 replaces the Owner screens with full UI in Phase 3, and
/// Member 4 replaces Notifications / LeaseLinkResolver with live Firestore logic.
class OwnerPhase1Scaffold extends ConsumerWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> actions;
  final Widget? body;

  const OwnerPhase1Scaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.actions = const [],
    this.body,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final user = ref.watch(authStateProvider).value?.user;

    return Scaffold(
      appBar: AppBar(
        leading: context.canPop()
            ? null
            : const Padding(
                padding: EdgeInsets.all(10),
                child: AppLogo(size: 32),
              ),
        title: Text(title),
        actions: [
          ...actions,
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.go(AppRoutes.ownerAccountProfile),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.lightBlue.withValues(alpha: 0.25),
                child: Text(
                  safeInitials(user?.fullName ?? 'O'),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: body ??
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 48, color: scheme.primary),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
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

class OwnerDashboardPlaceholderScreen extends ConsumerWidget {
  const OwnerDashboardPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    return OwnerPhase1Scaffold(
      title: 'Owner Dashboard',
      subtitle:
          'Welcome, ${user?.fullName ?? 'Owner'}. Live financial metrics and attention queue arrive in Phase 2 & 3.',
      icon: Icons.analytics_outlined,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              onTap: () => context.go(AppRoutes.ownerAccountProfile),
              leading: CircleAvatar(
                child: Text(safeInitials(user?.fullName ?? 'Owner')),
              ),
              title: Text(user?.fullName ?? 'Property Owner'),
              subtitle: const Text('Owner Mode • Unified Rentley App'),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.add_home_work_outlined),
                  title: const Text('Add Property & Lease Link'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.ownerAddProperty),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Search Tenant by NID'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.ownerTenantSearch),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.alarm_outlined),
                  title: const Text('Owner Reminders'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.ownerReminders),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OwnerPropertiesPlaceholderScreen extends StatelessWidget {
  const OwnerPropertiesPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OwnerPhase1Scaffold(
      title: 'My Properties',
      subtitle:
          'Property listing, availability, and shareable lease links will be built here in Phase 3.',
      icon: Icons.apartment_rounded,
      actions: [
        IconButton(
          tooltip: 'Add Property',
          icon: const Icon(Icons.add),
          onPressed: () => context.push(AppRoutes.ownerAddProperty),
        ),
      ],
    );
  }
}

class OwnerLeasesPlaceholderScreen extends ConsumerWidget {
  const OwnerLeasesPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    final isDemo = isDemoAccount(user?.email);
    final ratings = ref
        .watch(ratingsListProvider)
        .where((r) => r.fromRole == AccountType.propertyOwner)
        .toList();

    return OwnerPhase1Scaffold(
      title: 'Applications & Leases',
      subtitle: '',
      icon: Icons.description_outlined,
      body: !isDemo && ratings.isEmpty
          ? const EmptyView(
              message:
                  'No active leases or applications yet. Add a property and share its lease link to receive tenant applications.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (isDemo)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Active Demo Lease • Green View Residency Flat 2B',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text('Tenant: Samira Khan • ৳ 38,000/mo'),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => showRateUserSheet(
                              context: context,
                              ref: ref,
                              agreementId: 'lease-owner-2b',
                              propertyId: 'prop-owner-2b',
                              toUid: 'tenant-samira-002',
                              targetName: 'Samira Khan',
                              fromRole: AccountType.propertyOwner,
                            ),
                            icon: const Icon(Icons.rate_review_outlined),
                            label: const Text('Rate Tenant'),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final r in ratings)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.star_rounded,
                          color: Colors.amber),
                      title: Text('Rated Tenant • ${r.score}/5'),
                      subtitle: Text(r.comment),
                    ),
                  ),
              ],
            ),
    );
  }
}

class OwnerPaymentsPlaceholderScreen extends StatelessWidget {
  const OwnerPaymentsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const OwnerPhase1Scaffold(
      title: 'Payment Verification',
      subtitle:
          'Pending, confirmed, and rejected rent payment proofs will appear here.',
      icon: Icons.payments_outlined,
    );
  }
}

class OwnerProfilePlaceholderScreen extends ConsumerWidget {
  const OwnerProfilePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return OwnerPhase1Scaffold(
      title: 'Owner Profile',
      subtitle: '',
      icon: Icons.person_outline,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text(safeInitials(user?.fullName ?? 'Owner')),
              ),
              title: Text(user?.fullName ?? 'Property Owner'),
              subtitle: Text(user?.email ?? ''),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Mode'),
                  value: isDark,
                  onChanged: (v) =>
                      ref.read(themeModeProvider.notifier).toggleDark(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.swap_horiz_rounded),
                  title: const Text('Switch to Tenant Mode'),
                  subtitle: const Text('Use the same account as a Tenant'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await ref
                        .read(authStateProvider.notifier)
                        .switchRole(AccountType.tenant);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Sign Out',
                      style: TextStyle(color: Colors.red)),
                  onTap: () async {
                    await ref.read(authStateProvider.notifier).signOut();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OwnerAddPropertyPlaceholderScreen extends StatelessWidget {
  const OwnerAddPropertyPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const OwnerPhase1Scaffold(
      title: 'Add Property',
      subtitle:
          'Create a property with default lease terms and auto-generate a shareable lease link.',
      icon: Icons.add_home_work_outlined,
    );
  }
}

class TenantNidSearchPlaceholderScreen extends StatelessWidget {
  const TenantNidSearchPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const OwnerPhase1Scaffold(
      title: 'Search Tenant by NID',
      subtitle:
          'Enter an exact 10, 13, or 17 digit Bangladesh NID to review prospective tenant profile & ratings.',
      icon: Icons.manage_search_rounded,
    );
  }
}

class OwnerRemindersPlaceholderScreen extends StatelessWidget {
  const OwnerRemindersPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const OwnerPhase1Scaffold(
      title: 'Reminders',
      subtitle: 'Local rent-due and lease expiry reminders.',
      icon: Icons.alarm_outlined,
    );
  }
}

class NotificationsPlaceholderScreen extends ConsumerWidget {
  const NotificationsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value?.user;
    final isDemo = isDemoAccount(user?.email);
    final isOwner = user?.accountType == AccountType.propertyOwner;

    final demoItems = isOwner
        ? const [
            (
              title: 'Lease Edit Requested',
              body:
                  'Samira Khan requested rent review on Green View Residency Flat 2B.',
              time: 'Just now',
            ),
            (
              title: 'Payment Proof Received',
              body: '৳38,000 bKash slip uploaded for December rent.',
              time: '2h ago',
            ),
          ]
        : const [
            (
              title: 'Rent Due Reminder',
              body: 'Monthly rent of ৳75,000 + ৳8,000 service charge is due soon.',
              time: '1h ago',
            ),
            (
              title: 'Lease Agreement Ready',
              body: 'Review and confirm your Skyline Terrace Apt 5C terms.',
              time: 'Yesterday',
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
                    leading: const CircleAvatar(
                      child: Icon(Icons.notifications_active_outlined),
                    ),
                    title: Text(item.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(item.body),
                    trailing: Text(item.time,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                );
              },
            ),
    );
  }
}

class LeaseLinkResolverPlaceholderScreen extends StatelessWidget {
  final String token;

  const LeaseLinkResolverPlaceholderScreen({super.key, required this.token});

  @override
  Widget build(BuildContext context) {
    return OwnerPhase1Scaffold(
      title: 'Lease Link',
      subtitle: 'Resolving lease link token: $token',
      icon: Icons.link_rounded,
    );
  }
}
