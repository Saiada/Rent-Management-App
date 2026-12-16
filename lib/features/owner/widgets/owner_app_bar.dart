import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/formatters.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/app_logo.dart';
import '../../auth/providers/auth_providers.dart';

class OwnerAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final bool showModeChip;
  final bool showBackIfCanPop;
  final List<Widget> extraActions;

  const OwnerAppBar({
    super.key,
    required this.title,
    this.showModeChip = true,
    this.showBackIfCanPop = false,
    this.extraActions = const [],
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final user = ref.watch(authStateProvider).value?.user;

    return AppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: showBackIfCanPop,
      centerTitle: false,
      title: Row(
        children: [
          if (!showBackIfCanPop) ...[
            const AppLogo(size: 32),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: scheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          if (showModeChip) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.lightBlue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'OWNER',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        ...extraActions,
        IconButton(
          tooltip: 'Notifications',
          icon: Badge(
            smallSize: 8,
            child: Icon(
              Icons.notifications_outlined,
              color: scheme.onSurface,
            ),
          ),
          onPressed: () => context.push(AppRoutes.notifications),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12, left: 4),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.go(AppRoutes.ownerAccountProfile),
            child: CircleAvatar(
              radius: 17,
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
    );
  }
}
