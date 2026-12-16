import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/constants/formatters.dart';
import '../../../../core/models/auth_models.dart';
import '../../../../core/models/tenant_profile_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/presentation/auth_widgets.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../ratings/providers/ratings_providers.dart';
import '../providers/tenant_profile_providers.dart';

class TenantProfileScreen extends ConsumerStatefulWidget {
  const TenantProfileScreen({super.key});

  @override
  ConsumerState<TenantProfileScreen> createState() =>
      _TenantProfileScreenState();
}

class _TenantProfileScreenState extends ConsumerState<TenantProfileScreen> {
  bool _showFullNid = false;

  /// TRUST SCORE FORMULA (frontend-computed until the backend ships):
  ///   80 points max from average rating quality  (avg/5 × 80)
  /// Simple 0–100 score directly from average owner star rating:
  /// (avgRating / 5) * 100. No reviews -> neutral 50.
  static int computeTrustScore(List<OwnerReview> reviews) {
    if (reviews.isEmpty) return 50;
    final avg =
        reviews.fold<double>(0, (s, r) => s + r.rating) / reviews.length;
    return ((avg / 5) * 100).round().clamp(0, 100);
  }

  static double averageRating(List<OwnerReview> reviews) {
    if (reviews.isEmpty) return 0;
    return reviews.fold<double>(0, (s, r) => s + r.rating) / reviews.length;
  }

  String _maskNid(String nid, bool reveal) {
    if (reveal || nid.length < 8) return nid;
    return '${nid.substring(0, 4)}•••••••${nid.substring(nid.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tenantProfileProvider);
    final user = ref.watch(authStateProvider).value?.user;
    final nid = user?.nid;
    // UPDATED SECTION (Dark Mode & Mutual Ratings Integration)
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final submittedRatings = ref.watch(ratingsListProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: state.when(
          loading: () => const LoadingView(),
          error: (err, _) => ErrorView(
            message: err.toString(),
            onRetry: () =>
                ref.read(tenantProfileProvider.notifier).refresh(),
          ),
          data: (data) {
            // NEW UPDATE (Mutual Ratings — Owner Endorsements Filtered by UID)
            final extraOwnerReviews = submittedRatings
                .where((r) =>
                    r.fromRole == AccountType.propertyOwner &&
                    (r.toUid == user?.id ||
                        (isDemoAccount(user?.email) &&
                            r.toUid == 'tenant-demo-001')))
                .map(
                  (r) => OwnerReview(
                    authorName: r.fromName.isEmpty ? 'Property Owner' : r.fromName,
                    authorContextLabel: 'Owner Review',
                    rating: r.score.toDouble(),
                    text: r.comment,
                    verifiedLabel: 'Verified Owner Endorsement',
                  ),
                )
                .toList();
            final seenTenantReviewKeys = <String>{};
            final allReviews = <OwnerReview>[];
            for (final r in [...extraOwnerReviews, ...data.reviews]) {
              final key =
                  '${r.authorName.trim().toLowerCase()}|${r.text.trim().toLowerCase()}|${r.rating.toStringAsFixed(1)}';
              if (seenTenantReviewKeys.add(key)) {
                allReviews.add(r);
              }
            }
            final isFreshProfile = allReviews.isEmpty && data.totalCycles == 0;
            final score = computeTrustScore(allReviews);
            final avg = averageRating(allReviews);

            return RefreshIndicator(
              color: AppColors.navy,
              onRefresh: () =>
                  ref.read(tenantProfileProvider.notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  // ── Identity card ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: AppColors.navy,
                              child: Text(
                                safeInitials(user?.fullName ?? 'Tenant'),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(user?.fullName ?? 'Tenant',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold,
                                                color: scheme.onSurface)),
                                      ),
                                      // NEW UPDATE (Feedback #1 - Edit Profile Name)
                                      IconButton(
                                        tooltip: 'Edit Name',
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(Icons.edit_outlined,
                                            size: 18,
                                            color: scheme.onSurfaceVariant),
                                        onPressed: () async {
                                          final updated =
                                              await showEditProfileNameDialog(
                                            context,
                                            initialName: user?.fullName ?? '',
                                          );
                                          if (updated == null ||
                                              !context.mounted) {
                                            return;
                                          }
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
                                    '${data.occupation} • ${data.location}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 13),
                                  ),
                                  // UPDATED SECTION (Phone Number Display & Edit)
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
                                              : 'Add phone number (for lease contact)',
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
                                          final updated =
                                              await showEditPhoneDialog(
                                            context,
                                            initialPhone: user?.phone ?? '',
                                          );
                                          if (updated == null ||
                                              !context.mounted) {
                                            return;
                                          }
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
                                                  content: Text(
                                                      'Phone number copied.'),
                                                ),
                                              );
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // UPDATED SECTION (Working Notifications & QR ID Dialog)
                            IconButton(
                              tooltip: 'Notifications',
                              icon: Icon(Icons.notifications_outlined,
                                  color: scheme.onSurface),
                              onPressed: () =>
                                  context.push(AppRoutes.notifications),
                            ),
                            IconButton(
                              tooltip: 'Profile ID',
                              icon: Icon(Icons.qr_code_2,
                                  color: scheme.onSurface, size: 28),
                              onPressed: () => showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Rentley Tenant ID'),
                                  content: Text(
                                    'Name: ${user?.fullName ?? 'Tenant'}\nEmail: ${user?.email ?? ''}\nPhone: ${user?.phone.isNotEmpty == true ? user!.phone : 'Not added'}\nNID: ${nid != null ? _maskNid(nid.nidNumber, _showFullNid) : 'Not submitted'}',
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
                        if (nid != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE3F6EC),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified_user,
                                    size: 14, color: Color(0xFF1E9E5A)),
                                SizedBox(width: 6),
                                Text('SMART NID VERIFIED',
                                    style: TextStyle(
                                        color: Color(0xFF1E9E5A),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.pageBackground,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.lock_outline,
                                    size: 16, color: AppColors.mutedText),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'NID: ${_maskNid(nid.nidNumber, _showFullNid)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.navy),
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      setState(() => _showFullNid = !_showFullNid),
                                  child: Icon(
                                    _showFullNid
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 18,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ── Trust score (review-based) ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('RENTLEY TRUST SCORE',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          letterSpacing: 1)),
                                  const SizedBox(height: 6),
                                  Text.rich(
                                    TextSpan(
                                      children: [
                                        // UPDATED SECTION (Symmetric New State With Owner Profile)
                                        TextSpan(
                                          text: isFreshProfile ? 'New' : '$score',
                                          style: const TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white),
                                        ),
                                        if (!isFreshProfile)
                                          const TextSpan(
                                            text: ' / 100',
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.white54),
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
                                  children: [
                                    Icon(
                                      allReviews.isEmpty
                                          ? Icons.star_outline_rounded
                                          : Icons.star_rounded,
                                      color: allReviews.isEmpty
                                          ? Colors.white38
                                          : Colors.amber,
                                      size: 20,
                                    ),
                                    Text(
                                      allReviews.isEmpty
                                          ? ' —'
                                          : ' ${avg.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white),
                                    ),
                                  ],
                                ),
                                Text(
                                  allReviews.isEmpty
                                      ? 'No reviews yet'
                                      : 'Based on ${allReviews.length} verified\nowner reviews',
                                  textAlign: TextAlign.right,
                                  maxLines: 2,
                                  style: const TextStyle(
                                      color: Colors.white54, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _scoreStat(
                                '${((data.onTimePayCount / max(data.totalCycles, 1)) * 100).round()}%',
                                'On-Time Pay',
                                '${data.onTimePayCount} / ${data.totalCycles}'),
                            _scoreStat(
                                data.totalCycles == 0 ? '—' : '100%',
                                'Deposit Back',
                                data.depositBackLabel),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // ── Owner endorsements: latest 2 + See All ──
                  Row(
                    children: [
                      Expanded(
                        child: Text('Owner Endorsements',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: scheme.onSurface)),
                      ),
                      if (allReviews.isNotEmpty)
                        TextButton(
                          onPressed: () =>
                              _showAllReviews(context, allReviews),
                          child: const Text('See All',
                              style: TextStyle(
                                  color: AppColors.lightBlue,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (allReviews.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'No owner reviews yet. Reviews submitted by owners after renting will appear here.',
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                    )
                  else
                    for (final r in allReviews.take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ReviewCard(review: r),
                      ),
                  const SizedBox(height: 16),
                  // ── Active agreement (only the active one) ──
                  Text('Active Agreement',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface)),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: data.activeAgreementTitle.isEmpty
                        ? () => context.go(AppRoutes.browse)
                        : () => context.go(AppRoutes.history),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: data.activeAgreementTitle.isEmpty
                          ? Row(
                              children: [
                                Icon(Icons.info_outline,
                                    color: scheme.onSurfaceVariant),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'No active agreement yet. Tap to browse properties.',
                                    style: TextStyle(
                                        color: scheme.onSurfaceVariant),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.lightBlue.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(Icons.apartment_rounded,
                                      color: scheme.onSurface),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                                data.activeAgreementTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: scheme.onSurface)),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE3F6EC),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Text('Active',
                                                style: TextStyle(
                                                    color: Color(0xFF1E9E5A),
                                                    fontSize: 10,
                                                    fontWeight:
                                                        FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${data.activeAgreementAddress} • ${data.activeAgreementSinceLabel}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            color: scheme.onSurfaceVariant,
                                            fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.open_in_new,
                                    size: 18, color: scheme.onSurface),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // ── Preferences & Settings ──
                  Text('Preferences & Settings',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface)),
                  const SizedBox(height: 12),
                  // NEW UPDATE (Dark Mode Toggle)
                  _SettingsTile(
                    icon: Icons.dark_mode_outlined,
                    title: 'Dark Mode',
                    subtitle: 'Switch between light and dark theme',
                    trailing: Switch(
                      value: isDark,
                      activeThumbColor: AppColors.lightBlue,
                      onChanged: (v) =>
                          ref.read(themeModeProvider.notifier).toggleDark(v),
                    ),
                  ),
                  // NEW UPDATE (Tenant -> Owner Role Switch)
                  _SettingsTile(
                    icon: Icons.swap_horiz_rounded,
                    title: 'Switch to Owner Mode',
                    subtitle: 'Use the same account to manage properties',
                    trailing: Icon(Icons.chevron_right, color: scheme.onSurface),
                    onTap: () => ref
                        .read(authStateProvider.notifier)
                        .switchRole(AccountType.propertyOwner),
                  ),
                  _SettingsTile(
                    icon: Icons.alarm,
                    title: 'Rent Due Reminders',
                    subtitle: 'Alerts 3 days prior via SMS and in-app',
                    trailing: Switch(
                      value: ref.watch(rentRemindersProvider),
                      activeThumbColor: AppColors.navy,
                      onChanged: (v) => ref
                          .read(rentRemindersProvider.notifier)
                          .setValue(v),
                    ),
                  ),
                  _SettingsTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Receipt Auto-Download',
                    subtitle:
                        'Save a one-page PDF receipt for every confirmed payment',
                    trailing: Switch(
                      value: ref.watch(receiptAutoDownloadProvider),
                      activeThumbColor: AppColors.navy,
                      onChanged: (v) => ref
                          .read(receiptAutoDownloadProvider.notifier)
                          .setValue(v),
                    ),
                  ),
                  _SettingsTile(
                    icon: Icons.receipt_outlined,
                    title: 'View Sample Receipt',
                    subtitle: 'Preview the one-page payment receipt',
                    trailing: Icon(Icons.chevron_right,
                        color: scheme.onSurface),
                    onTap: () => showReceiptSheet(context),
                  ),
                  const SizedBox(height: 8),
                  _SettingsTile(
                    icon: Icons.logout,
                    title: 'Sign Out of Rentley',
                    // UPDATED SECTION (Replace Placeholder Subtitle)
                    subtitle: 'Sign out from this device',
                    titleColor: Colors.red,
                    iconColor: Colors.red,
                    trailing: const Icon(Icons.chevron_right,
                        color: Colors.red),
                    onTap: () => _confirmSignOut(context),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _scoreStat(String value, String label, String sub) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.greenAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAllReviews(BuildContext context, List<OwnerReview> reviews) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E6EF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('All Owner Endorsements',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy)),
            const SizedBox(height: 12),
            for (final r in reviews)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ReviewCard(review: r),
              ),
          ],
        ),
      ),
    );
  }

  void _confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out of Rentley?'),
        content: const Text(
            'You will need to sign in again to access your Rentley account.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authStateProvider.notifier).signOut();
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final OwnerReview review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.lightBlue.withValues(alpha: 0.2),
                child: Text(
                  safeInitials(review.authorName),
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: scheme.onSurface,
                            fontSize: 14)),
                    Text(review.authorContextLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 11)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('★ ${review.rating}',
                    style: TextStyle(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(left: 10),
            decoration: const BoxDecoration(
              border: Border(
                  left: BorderSide(color: AppColors.lightBlue, width: 3)),
            ),
            child: Text('"${review.text}"',
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: scheme.onSurface,
                    fontSize: 13,
                    height: 1.4)),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.verified_outlined,
                  size: 14, color: AppColors.greenAccent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(review.verifiedLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 11)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final Color? titleColor;
  final Color? iconColor;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.titleColor,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // UPDATED SECTION (Dark Mode ListTile Material Wrapper)
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor:
                (iconColor ?? scheme.primary).withValues(alpha: 0.12),
            child: Icon(icon, color: iconColor ?? scheme.primary, size: 20),
          ),
          title: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: titleColor ?? scheme.onSurface)),
          subtitle: Text(subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          trailing: trailing,
        ),
      ),
    );
  }
}

/// One-page payment receipt — shown as a preview sheet now; the same
/// layout becomes the PDF body when the backend adds receipts.
void showReceiptSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E6EF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0E6EF)),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.home_work_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(height: 8),
                const Text('RENTLEY',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                        letterSpacing: 2)),
                const SizedBox(height: 2),
                const Text('RENT PAYMENT RECEIPT',
                    style: TextStyle(
                        fontSize: 11,
                        color: AppColors.mutedText,
                        letterSpacing: 1)),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                const _ReceiptRow(label: 'Property', value: 'Skyline Terrace • Apt 5C'),
                const _ReceiptRow(label: 'Invoice', value: 'May 2025'),
                const _ReceiptRow(label: 'Method', value: 'Digital Proof • CityTouch'),
                const _ReceiptRow(label: 'Reference', value: 'CTX9948201'),
                const _ReceiptRow(label: 'Date', value: '01 May 2025, 11:30 AM'),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.pageBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Text('Amount Received',
                            style: TextStyle(color: AppColors.mutedText)),
                      ),
                      Text('৳83,000',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.navy)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle,
                        color: AppColors.greenAccent, size: 18),
                    SizedBox(width: 6),
                    Text('PAID — Owner verified',
                        style: TextStyle(
                            color: AppColors.greenAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text(
                        'Receipt downloaded (demo — PDF generation arrives with the backend).')),
              );
            },
            icon: const Icon(Icons.download_outlined),
            label: const Text('Download Receipt (PDF)'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  const _ReceiptRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    color: AppColors.mutedText, fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Flexible(
            flex: 2,
            child: Text(value,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
        ],
      ),
    );
  }
}