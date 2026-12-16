import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/widgets/responsive.dart';
import '../../notifications/providers/notifications_providers.dart';

class TenantShell extends ConsumerWidget {
  final Widget child;
  final int currentIndex;

  const TenantShell({
    super.key,
    required this.child,
    required this.currentIndex,
  });

  static const _destinations = [
    (icon: Icons.grid_view_rounded, label: 'Home'),
    (icon: Icons.search_rounded, label: 'Browse'),
    (icon: Icons.history_rounded, label: 'History'), // was: Agreements
    (icon: Icons.payments_outlined, label: 'Payments'),
    (icon: Icons.person_outline_rounded, label: 'Profile'),
  ];

  static const _routes = [
    AppRoutes.tenantDashboard,
    AppRoutes.browse,
    AppRoutes.history,
    AppRoutes.payments,
    AppRoutes.profile,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep cross-user Firestore notifications listener active across all tenant tabs.
    ref.watch(inAppNotificationsProvider);
    // UPDATED SECTION (Dark Mode Support)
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
              unselectedIconTheme:
                  IconThemeData(color: scheme.onSurfaceVariant),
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
            const VerticalDivider(width: 1, color: Color(0xFFE0E6EF)),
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