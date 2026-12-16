import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/constants/formatters.dart';
import '../../../../core/models/auth_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../auth/presentation/auth_widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../ratings/providers/ratings_providers.dart';
import '../../widgets/owner_app_bar.dart';
import '../providers/owner_profile_providers.dart';

class _EndorsementEntry {
  final String authorName;
  final String contextLabel;
  final double rating;
  final String comment;
  final String verifiedLabel;

  const _EndorsementEntry({
    required this.authorName,
    required this.contextLabel,
    required this.rating,
    required this.comment,
    required this.verifiedLabel,
  });
}

class OwnerAccountProfileScreen extends ConsumerStatefulWidget {
  const OwnerAccountProfileScreen({super.key});

  @override
  ConsumerState<OwnerAccountProfileScreen> createState() =>
      _OwnerAccountProfileScreenState();
}

class _OwnerAccountProfileScreenState
    extends ConsumerState<OwnerAccountProfileScreen> {
  // NEW UPDATE (Feedback #4 - Show / Hide Own NID on Owner Profile)
  bool _showFullNid = false;

  String _maskNid(String n, bool reveal) => (reveal || n.length < 8)
      ? n
      : '${n.substring(0, 4)}•••••••${n.substring(n.length - 4)}';

  void _showAllEndorsements(
    BuildContext context,
    List<_EndorsementEntry> entries,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'All Tenant Endorsements (${entries.length})',
              style: Theme.of(ctx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OwnerEndorsementCard(entry: e),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value?.user;
    final isDemo = isDemoAccount(user?.email);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final paymentAlerts = ref.watch(ownerPaymentAlertsProvider);
    final leaseAlerts = ref.watch(ownerLeaseAlertsProvider);
    final scheme = Theme.of(context).colorScheme;

    final seenReviewIds = <String>{};
    final liveReviews = ref
        .watch(ratingsListProvider)
        .where((r) =>
            r.fromRole == AccountType.tenant &&
            (r.toUid == user?.id || (isDemo && r.toUid == 'owner-rafiq')) &&
            seenReviewIds.add(r.documentId))
        .map(
          (r) => _EndorsementEntry(
            authorName: r.fromName.isEmpty ? 'Rentley Tenant' : r.fromName,
            contextLabel: 'Facility Rating: ${r.facilityScore ?? r.score}/5',
            rating: r.score.toDouble(),
            comment: r.comment,
            verifiedLabel: 'Verified Tenant Review',
          ),
        )
        .toList();

    final demoEndorsements = isDemo
        ? const [
            _EndorsementEntry(
              authorName: 'Samira Khan',
              contextLabel: 'Tenant • Green View Residency Flat 2B',
              rating: 5.0,
              comment:
                  'Very responsive owner. Security deposit terms are transparent and maintenance requests are resolved the same day.',
              verifiedLabel: 'Verified Tenant Endorsement',
            ),
            _EndorsementEntry(
              authorName: 'Sadia Islam',
              contextLabel: 'Tenant • Royal Orchid Flat 6B',
              rating: 4.9,
              comment:
                  'Clear digital payment receipts every month and respectful communication throughout the lease.',
              verifiedLabel: 'Verified Lease Completion',
            ),
          ]
        : const <_EndorsementEntry>[];

    final allEndorsements = [...liveReviews, ...demoEndorsements];
    final avgRating = allEndorsements.isEmpty
        ? 0.0
        : allEndorsements.fold<double>(0, (s, r) => s + r.rating) /
            allEndorsements.length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const OwnerAppBar(title: 'Owner Profile'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.navy,
                    child: Text(
                      safeInitials(user?.fullName ?? 'Owner'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user?.fullName ?? 'Property Owner',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            // NEW UPDATE (Feedback #1 - Edit Profile Name)
                            IconButton(
                              tooltip: 'Edit Name',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.edit_outlined,
                                  size: 17, color: scheme.onSurfaceVariant),
                              onPressed: () async {
                                final updated = await showEditProfileNameDialog(
                                  context,
                                  initialName: user?.fullName ?? '',
                                );
                                if (updated == null || !context.mounted) return;
                                final err = await ref
                                    .read(authStateProvider.notifier)
                                    .updateProfileName(updated);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        err ??
                                            'Profile name updated to $updated.',
                                      ),
                                    ),
                                  );
                              },
                            ),
                          ],
                        ),
                        Text(
                          user?.email ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        // NEW UPDATE (Owner Phone Display & Edit)
                        Row(
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                user?.phone.isNotEmpty == true
                                    ? user!.phone
                                    : 'Add phone number',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Edit Phone',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 15,
                                color: scheme.onSurfaceVariant,
                              ),
                              onPressed: () async {
                                final updated = await showEditPhoneDialog(
                                  context,
                                  initialPhone: user?.phone ?? '',
                                );
                                if (updated == null || !context.mounted) return;
                                final err = await ref
                                    .read(authStateProvider.notifier)
                                    .updatePhoneNumber(updated);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        err ??
                                            'Phone number updated to $updated.',
                                      ),
                                    ),
                                  );
                              },
                            ),
                            if (user?.phone.isNotEmpty == true)
                              IconButton(
                                tooltip: 'Copy Phone',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                icon: Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: scheme.primary,
                                ),
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: user!.phone),
                                  ).catchError((_) {});
                                  ScaffoldMessenger.of(context)
                                    ..clearSnackBars()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content: Text('Phone number copied.'),
                                      ),
                                    );
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.greenAccent
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                user?.nid != null
                                    ? 'NID Verified ✓ • ${_maskNid(user!.nid!.nidNumber, _showFullNid)}'
                                    : 'Verified Owner Mode',
                                style: const TextStyle(
                                  color: AppColors.greenAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (user?.nid != null)
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () => setState(
                                    () => _showFullNid = !_showFullNid),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _showFullNid
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 14,
                                        color: AppColors.navy,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _showFullNid ? 'Hide' : 'Show',
                                        style: const TextStyle(
                                          color: AppColors.navy,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Owner QR ID',
                    icon: Icon(Icons.qr_code_2, color: scheme.onSurface),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Rentley Owner ID'),
                        content: Text(
                          'Name: ${user?.fullName ?? 'Owner'}\nEmail: ${user?.email ?? ''}\nPhone: ${user?.phone.isNotEmpty == true ? user!.phone : 'Not added'}\nNID: ${user?.nid != null ? _maskNid(user!.nid!.nidNumber, _showFullNid) : 'Verified'}',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Navy Owner Reputation Hero Card (symmetric with Tenant Trust Score)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'OWNER REPUTATION',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: allEndorsements.isEmpty
                                      ? 'New'
                                      : avgRating.toStringAsFixed(2),
                                  style: const TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                if (allEndorsements.isNotEmpty)
                                  const TextSpan(
                                    text: ' / 5.0',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.white54,
                                    ),
                                  ),
                              ],
                            ),
                            maxLines: 1,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < 5; i++)
                              Icon(
                                allEndorsements.isEmpty
                                    ? Icons.star_outline_rounded
                                    : Icons.star_rounded,
                                color: allEndorsements.isEmpty
                                    ? Colors.white38
                                    : Colors.amber,
                                size: 17,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Based on ${allEndorsements.length} verified\ntenant reviews',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white24),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _reputationStat(
                      isDemo ? '98%' : '—',
                      'Response Rate',
                    ),
                    _reputationStat(
                      isDemo ? '100%' : '—',
                      'Deposit Fair Return',
                    ),
                    _reputationStat(
                      '${allEndorsements.length}',
                      'Reviews',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tenant Endorsements',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (allEndorsements.isNotEmpty)
                TextButton(
                  onPressed: () =>
                      _showAllEndorsements(context, allEndorsements),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      color: AppColors.lightBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (allEndorsements.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'No tenant reviews yet. Verified endorsements submitted by your tenants will appear here.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ),
            )
          else
            for (final entry in allEndorsements.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OwnerEndorsementCard(entry: entry),
              ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Switch between light and dark theme'),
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
                  onTap: () => ref
                      .read(authStateProvider.notifier)
                      .switchRole(AccountType.tenant),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Payment Alerts'),
                  subtitle: const Text('Notify when tenants upload rent proofs'),
                  value: paymentAlerts,
                  onChanged: (v) => ref
                      .read(ownerPaymentAlertsProvider.notifier)
                      .setValue(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.description_outlined),
                  title: const Text('Lease Alerts'),
                  subtitle: const Text('Notify on applications & negotiations'),
                  value: leaseAlerts,
                  onChanged: (v) =>
                      ref.read(ownerLeaseAlertsProvider.notifier).setValue(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.alarm_outlined),
                  title: const Text('Manage Reminders'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.ownerReminders),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Sign out of Rentley?'),
                        content: const Text(
                          'You will need to sign in again to access your Rentley account.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await ref.read(authStateProvider.notifier).signOut();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reputationStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _OwnerEndorsementCard extends StatelessWidget {
  final _EndorsementEntry entry;
  const _OwnerEndorsementCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.lightBlue.withValues(alpha: 0.2),
                  child: Text(
                    safeInitials(entry.authorName),
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        entry.contextLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '★ ${entry.rating.toStringAsFixed(1)}',
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(left: 10),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.lightBlue, width: 3),
                ),
              ),
              child: Text(
                '"${entry.comment}"',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: scheme.onSurface,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 14,
                  color: AppColors.greenAccent,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    entry.verifiedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
