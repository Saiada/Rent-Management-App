import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/widgets/responsive.dart';
import '../../notifications/providers/notifications_providers.dart';

class OwnerShell extends ConsumerWidget {
  final Widget child;
  final int currentIndex;

  const OwnerShell({
    super.key,
    required this.child,
    required this.currentIndex,
  });

  static const _destinations = [
    (icon: Icons.grid_view_rounded, label: 'Home'),
    (icon: Icons.apartment_rounded, label: 'Properties'),
    (icon: Icons.description_outlined, label: 'Leases'),
    (icon: Icons.payments_outlined, label: 'Payments'),
    (icon: Icons.person_outline_rounded, label: 'Profile'),
  ];

  static const _routes = [
    AppRoutes.ownerDashboard,
    AppRoutes.ownerProperties,
    AppRoutes.ownerLeases,
    AppRoutes.ownerPayments,
    AppRoutes.ownerAccountProfile,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep cross-user Firestore notifications listener active across all owner tabs.
    ref.watch(inAppNotificationsProvider);
    final scheme = Theme.of(context).colorScheme;
    if (Responsive.isWide(context)) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: currentIndex,
              onDestinationSelected: (i) => context.go(_routes[i]),
              labelType: NavigationRailLabelType.all,
              backgroundColor: scheme.surface,
              selectedIconTheme: IconThemeData(color: scheme.primary),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    label: Text(
                      d.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 11, letterSpacing: 0),
          ),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: (i) => context.go(_routes[i]),
          destinations: [
            for (final d in _destinations)
              NavigationDestination(icon: Icon(d.icon), label: d.label),
          ],
        ),
      ),
    );
  }
}
