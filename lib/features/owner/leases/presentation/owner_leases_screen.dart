import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/constants/validators.dart';
import '../../../../core/models/auth_models.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/lease_communication_sheet.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../ratings/presentation/rate_user_sheet.dart';
import '../../../ratings/providers/ratings_providers.dart';
import '../../tenant_search/presentation/owner_tenant_profile_screen.dart';
import '../../tenant_search/providers/tenant_search_providers.dart';
import '../../widgets/owner_app_bar.dart';
import '../providers/owner_leases_providers.dart';
import 'owner_lease_detail_screen.dart';

class OwnerLeasesScreen extends ConsumerWidget {
  const OwnerLeasesScreen({super.key});

  String _maskNid(String n) =>
      n.length < 8 ? n : '${n.substring(0, 4)}•••••••${n.substring(n.length - 4)}';

  String _fmtDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(ownerLeasesTabProvider);
    final state = ref.watch(ownerLeasesProvider);
    final currentOwnerId = ref.watch(authStateProvider).value?.user?.id ?? '';
    final ownerRatings = ref
        .watch(ratingsListProvider)
        .where((r) =>
            r.fromRole == AccountType.propertyOwner &&
            (currentOwnerId.isEmpty || r.fromUid == currentOwnerId))
        .toList();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const OwnerAppBar(title: 'Applications & Leases'),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.read(ownerLeasesProvider.notifier).refresh(),
        ),
        data: (workspace) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: _SubTabSwitch(
                selected: tab,
                activeCount: workspace.activeLeases.length,
                appCount: workspace.applications.length,
                templateCount: workspace.templates.length,
                onChanged: (i) =>
                    ref.read(ownerLeasesTabProvider.notifier).state = i,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.navy,
                onRefresh: () =>
                    ref.read(ownerLeasesProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    if (tab == 0)
                      _ActiveLeasesTab(
                        leases: workspace.activeLeases,
                        applications: workspace.applications,
                        ownerRatings: ownerRatings,
                        maskNid: _maskNid,
                        fmtDate: _fmtDate,
                      )
                    else if (tab == 1)
                      _ApplicationsTab(
                        applications: workspace.applications,
                        maskNid: _maskNid,
                        scheme: scheme,
                      )
                    else
                      _TemplatesTab(
                        templates: workspace.templates,
                        activePropertyIds: workspace.activeLeases
                            .map((l) => l.propertyId)
                            .toSet(),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTabSwitch extends StatelessWidget {
  final int selected;
  final int activeCount;
  final int appCount;
  final int templateCount;
  final ValueChanged<int> onChanged;

  const _SubTabSwitch({
    required this.selected,
    required this.activeCount,
    required this.appCount,
    required this.templateCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labels = [
      'Active ($activeCount)',
      'Requests ($appCount)',
      'Templates ($templateCount)',
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
                  decoration: BoxDecoration(
                    color: selected == i ? scheme.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: selected == i
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveLeasesTab extends ConsumerWidget {
  final List<OwnerActiveLease> leases;
  final List<OwnerApplicationItem> applications;
  final List<dynamic> ownerRatings;
  final String Function(String) maskNid;
  final String Function(DateTime) fmtDate;

  const _ActiveLeasesTab({
    required this.leases,
    required this.applications,
    required this.ownerRatings,
    required this.maskNid,
    required this.fmtDate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    if (leases.isEmpty && ownerRatings.isEmpty) {
      return const EmptyView(
        icon: Icons.description_outlined,
        message:
            'No active leases yet. Approve a tenant application or share a lease link to start.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final lease in leases)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Demo Lease • ${lease.propertyTitle}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lease.address,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tenant: ${lease.tenantName} • Rent ${formatBdt(lease.monthlyRent)} + Service ${formatBdt(lease.serviceCharge)} = ${formatBdt(lease.monthlyRent + lease.serviceCharge)}/mo',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Connected NID: ${maskNid(lease.tenantNid)} • ${fmtDate(lease.startDate)} – ${fmtDate(lease.endDate)}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    if (lease.tenantPhone.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 14,
                            color: AppColors.greenAccent,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Tenant Phone: ${lease.tenantPhone}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy Phone',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 26,
                              minHeight: 26,
                            ),
                            icon: Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: scheme.primary,
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: lease.tenantPhone),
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
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Deposit: ${formatBdt(lease.securityDeposit)} • Notice: ${lease.noticeDays} days',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    if (lease.vacateNoticeSubmitted) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (lease.vacateAcceptedByOwner
                                  ? AppColors.greenAccent
                                  : Colors.orange)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lease.vacateAcceptedByOwner
                                  ? 'Vacate Notice Accepted ✓ (Move-out: ${fmtDate(lease.endDate)})'
                                  : 'Tenant Submitted 2-Month Vacate Notice • Proposed Move-out: ${fmtDate(lease.endDate)}',
                              style: TextStyle(
                                color: lease.vacateAcceptedByOwner
                                    ? AppColors.greenAccent
                                    : Colors.orange.shade800,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: lease.endDate,
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 730)),
                                    );
                                    if (picked == null || !context.mounted) {
                                      return;
                                    }
                                    await ref
                                        .read(ownerLeasesProvider.notifier)
                                        .acceptVacateNotice(
                                          lease.id,
                                          updatedEndDate: picked,
                                        );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Move-out updated to ${fmtDate(picked)} & vacate notice accepted.',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.edit_calendar_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Edit Move-Out Date'),
                                ),
                                if (!lease.vacateAcceptedByOwner)
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.greenAccent,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () async {
                                      await ref
                                          .read(ownerLeasesProvider.notifier)
                                          .acceptVacateNotice(lease.id);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Vacate notice accepted & tenant notified.'),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 16,
                                    ),
                                    label: const Text('Accept Notice'),
                                  ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.navy,
                                  ),
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text(
                                            'Complete Lease Handover?'),
                                        content: Text(
                                          'Mark ${lease.propertyTitle} as completed, mark property vacant for re-listing, and clear ${lease.tenantName}\'s active lease?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: const Text('Cancel'),
                                          ),
                                          FilledButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child:
                                                const Text('Complete Handover'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (ok != true || !context.mounted) return;
                                    await ref
                                        .read(ownerLeasesProvider.notifier)
                                        .completeLeaseHandover(lease);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Lease completed & unit marked vacant.'),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.home_work_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Complete Handover'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    OwnerLeaseDetailScreen(lease: lease),
                              ),
                            ),
                            icon: const Icon(Icons.article_outlined, size: 18),
                            label: const Text('View Full Lease'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => showRateUserSheet(
                              context: context,
                              ref: ref,
                              agreementId: lease.id,
                              propertyId: lease.propertyId,
                              toUid: lease.tenantId,
                              targetName: lease.tenantName,
                              fromRole: AccountType.propertyOwner,
                            ),
                            icon: const Icon(Icons.rate_review_outlined,
                                size: 18),
                            label: const Text('Rate Tenant'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        for (final r in ownerRatings)
          Builder(
            builder: (_) {
              final tenantName = leases
                      .where((l) => l.tenantId == r.toUid)
                      .map((l) => l.tenantName)
                      .firstOrNull ??
                  applications
                      .where((a) => a.tenantId == r.toUid)
                      .map((a) => a.tenantName)
                      .firstOrNull ??
                  'Tenant';
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.star_rounded, color: Colors.amber),
                  title: Text('Rated $tenantName • ${r.score}/5'),
                  subtitle: Text(r.comment),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _ApplicationsTab extends ConsumerWidget {
  final List<OwnerApplicationItem> applications;
  final String Function(String) maskNid;
  final ColorScheme scheme;

  const _ApplicationsTab({
    required this.applications,
    required this.maskNid,
    required this.scheme,
  });

  Future<void> _openTenantProfile(
    BuildContext context,
    WidgetRef ref,
    OwnerApplicationItem app,
  ) async {
    await ref.read(ownerLeasesProvider.notifier).markNidReviewed(app.id);
    final profile = await loadTenantProfileForApplication(app);
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerTenantProfileScreen(tenant: profile),
      ),
    );
  }

  Future<void> _confirmDecision(
    BuildContext context,
    WidgetRef ref,
    OwnerApplicationItem app,
    bool approve,
  ) async {
    // NEW UPDATE (Mini Phase 2.1 One Active Lease Rule Safeguard)
    if (approve && !app.canActivateNow) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tenant Has Another Active Lease'),
          content: Text(
            '${app.tenantName} currently has an active lease ending ${app.currentLeaseEndLabel ?? 'later'} and has not submitted their 2-month vacate notice yet.\n\nA tenant can hold only one active lease at a time. Ask them to submit vacate notice first or request an advance move-in date.',
          ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Understood'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Approve Application?' : 'Reject Application?'),
        content: Text(
          approve
              ? 'Approve ${app.tenantName} for ${app.propertyTitle} (${app.unitLabel}) starting ${app.requestedMoveInMonth}? Any negotiated terms apply to this tenant only; the unit template stays unchanged.'
              : 'Reject ${app.tenantName}\'s application for ${app.propertyTitle} (${app.unitLabel})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  approve ? AppColors.greenAccent : AppColors.redAccent,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (approve) {
      final err =
          await ref.read(ownerLeasesProvider.notifier).approveApplication(app.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              err ?? 'Application approved & lease added for ${app.tenantName}.',
            ),
          ),
        );
    } else {
      await ref.read(ownerLeasesProvider.notifier).rejectApplication(app.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Application rejected.')),
        );
    }
  }

  Future<void> _counterOffer(
    BuildContext context,
    WidgetRef ref,
    OwnerApplicationItem app,
  ) async {
    final res = await showDialog<({int rent, String note, bool sharePhone})>(
      context: context,
      builder: (_) => _CounterOfferDialog(
        tenantName: app.tenantName,
        initialRent: app.proposedRent ?? app.monthlyRent,
        initialSharePhone: app.ownerPhone.isNotEmpty,
      ),
    );
    if (res == null || !context.mounted) return;
    await ref.read(ownerLeasesProvider.notifier).counterOfferApplication(
          app.id,
          proposedRent: res.rent,
          note: res.note,
          sharePhone: res.sharePhone,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Counter-offer sent to ${app.tenantName}.')),
    );
  }

  Future<void> _openMessages(
    BuildContext context,
    WidgetRef ref,
    OwnerApplicationItem app,
  ) async {
    final ownerName =
        ref.read(authStateProvider).value?.user?.fullName ?? 'Owner';
    final canWrite = app.status == OwnerApplicationStatus.pending ||
        app.status == OwnerApplicationStatus.negotiating ||
        app.status == OwnerApplicationStatus.ownerApproved;
    await LeaseCommunicationSheet.show(
      context,
      title: 'Messages • ${app.tenantName}',
      subtitle: '${app.propertyTitle} (${app.unitLabel})',
      currentUserRole: 'owner',
      currentUserName: ownerName,
      initialMessages: app.messages,
      canWrite: canWrite,
      initialSharePhone: app.ownerPhone.isNotEmpty,
      sharePhoneLabel: 'Share my phone number with tenant',
      initialProposedRent: app.proposedRent,
      onSend: ({
        required String message,
        int? proposedRent,
        required bool sharePhone,
      }) =>
          ref.read(ownerLeasesProvider.notifier).sendOwnerMessage(
                app.id,
                message: message,
                proposedRent: proposedRent,
                sharePhone: sharePhone,
              ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (applications.isEmpty) {
      return const EmptyView(
        icon: Icons.assignment_outlined,
        message: 'No tenant applications or negotiation requests yet.',
      );
    }

    return Column(
      children: [
        for (final app in applications)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${app.propertyTitle} • ${app.unitLabel}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${app.tenantName} • ${app.tenantOccupation} • ★ ${app.tenantRating}',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _appStatusChip(app),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Asking Rent: ${formatBdt(app.monthlyRent)}/mo${app.proposedRent != null ? ' • Proposed: ${formatBdt(app.proposedRent!)}/mo' : ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Move-in: ${app.requestedMoveInMonth} • Submitted ${app.submittedAtLabel}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    // NEW UPDATE (Mini Phase 4.1 - Safe Tenant Phone Access)
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          (app.status == OwnerApplicationStatus.approved ||
                                  app.sharePhoneBeforeApproval)
                              ? Icons.phone_outlined
                              : Icons.lock_outline,
                          size: 13,
                          color: (app.status == OwnerApplicationStatus.approved ||
                                  app.sharePhoneBeforeApproval)
                              ? AppColors.greenAccent
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            (app.status == OwnerApplicationStatus.approved ||
                                    app.status ==
                                        OwnerApplicationStatus.ownerApproved ||
                                    app.sharePhoneBeforeApproval)
                                ? 'Phone: ${app.tenantPhone.isEmpty ? 'Not added' : app.tenantPhone}'
                                : 'Phone: Hidden until lease approval (use Counter-Offer to message)',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if ((app.status == OwnerApplicationStatus.approved ||
                                app.status ==
                                    OwnerApplicationStatus.ownerApproved ||
                                app.sharePhoneBeforeApproval) &&
                            app.tenantPhone.trim().isNotEmpty)
                          IconButton(
                            tooltip: 'Copy Phone',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 26,
                              minHeight: 26,
                            ),
                            icon: Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: scheme.primary,
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: app.tenantPhone),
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
                    if (app.hasCurrentActiveLease) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (app.vacateNoticeSubmitted
                                  ? AppColors.greenAccent
                                  : Colors.orange)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          app.vacateNoticeSubmitted
                              ? 'Active Lease (Ends ${app.currentLeaseEndLabel}) • 2-Month Vacate Notice Submitted ✓ — Eligible for ${app.requestedMoveInMonth}'
                              : 'On Active Lease (Ends ${app.currentLeaseEndLabel}) • No Vacate Notice Yet — Cannot activate until notice is submitted',
                          style: TextStyle(
                            color: app.vacateNoticeSubmitted
                                ? AppColors.greenAccent
                                : Colors.orange.shade800,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    if (app.messages.isNotEmpty) ...[
                      // NEW UPDATE (Mini Phase 4.1 - Initial Communication Thread)
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Communication Thread (${app.messages.length})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            for (final m in app.messages)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  '${m.senderRole == 'owner' ? 'You' : app.tenantName} (${m.timestampLabel}): ${m.message}${m.proposedRent != null ? ' [${formatBdt(m.proposedRent!)}/mo]' : ''}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ] else if (app.negotiationNote != null &&
                        app.negotiationNote!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          app.negotiationNote!,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              _openTenantProfile(context, ref, app),
                          icon: const Icon(
                            Icons.person_search_outlined,
                            size: 16,
                          ),
                          label: const Text('View Tenant Profile'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openMessages(context, ref, app),
                          icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 16,
                          ),
                          label: Text('Messages (${app.messages.length})'),
                        ),
                        if (app.status == OwnerApplicationStatus.pending ||
                            app.status == OwnerApplicationStatus.negotiating)
                          OutlinedButton(
                            onPressed: () => _counterOffer(context, ref, app),
                            child: const Text('Counter-Offer'),
                          ),
                      ],
                    ),
                    if (app.status == OwnerApplicationStatus.pending ||
                        app.status == OwnerApplicationStatus.negotiating) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.redAccent,
                                side: const BorderSide(
                                    color: AppColors.redAccent),
                              ),
                              onPressed: () =>
                                  _confirmDecision(context, ref, app, false),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.greenAccent,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () =>
                                  _confirmDecision(context, ref, app, true),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _appStatusChip(OwnerApplicationItem app) {
    final isNegDeclined = app.status == OwnerApplicationStatus.rejected &&
        (app.proposedRent != null ||
            app.messages.any((m) => m.proposedRent != null) ||
            (app.negotiationNote?.toLowerCase().contains('negotiat') ?? false));
    final (label, color) = switch (app.status) {
      OwnerApplicationStatus.pending => ('Pending', Colors.orange),
      OwnerApplicationStatus.negotiating => ('Negotiating', AppColors.lightBlue),
      OwnerApplicationStatus.ownerApproved => (
          'Awaiting Tenant Confirm',
          AppColors.lightBlue
        ),
      OwnerApplicationStatus.approved => ('Approved', AppColors.greenAccent),
      OwnerApplicationStatus.completed => ('Completed', AppColors.navy),
      OwnerApplicationStatus.rejected => (
          isNegDeclined ? 'Negotiation Declined' : 'Application Declined',
          AppColors.redAccent
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _TemplatesTab extends ConsumerWidget {
  final List<OwnerLeaseTemplate> templates;
  final Set<String> activePropertyIds;
  const _TemplatesTab({
    required this.templates,
    required this.activePropertyIds,
  });

  Future<void> _editTemplate(
    BuildContext context,
    WidgetRef ref,
    OwnerLeaseTemplate tpl,
  ) async {
    final updated = await showDialog<OwnerLeaseTemplate>(
      context: context,
      builder: (_) => _EditTemplateDialog(template: tpl),
    );
    if (updated == null || !context.mounted) return;
    await ref.read(ownerLeasesProvider.notifier).updateTemplate(updated);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Lease template updated.')),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    if (templates.isEmpty) {
      return const EmptyView(
        icon: Icons.rule_folder_outlined,
        message: 'No lease templates yet. Add a property to generate defaults.',
      );
    }

    return Column(
      children: [
        for (final tpl in templates) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tpl.propertyTitle,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tpl.propertyAddress,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (activePropertyIds.contains(tpl.propertyId))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Active Lease — Locked',
                              style: TextStyle(
                                color: Colors.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Rent: ${formatBdt(tpl.monthlyRent)} • Deposit: ${formatBdt(tpl.securityDeposit)} • Service: ${formatBdt(tpl.serviceCharge)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${tpl.leaseDurationMonths} mos • ${tpl.noticeDays} days notice • ${tpl.paymentWindow} • ${tpl.paymentMethod}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Preference: ${tpl.tenantPreference} • Utilities: ${tpl.tenantPaysUtilities ? 'Tenant' : 'Owner'} • Mutual renewal: ${tpl.renewalByMutualAgreement ? 'Yes' : 'No'}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    if (tpl.houseRules.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Rules: ${tpl.houseRules.trim()}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    if (activePropertyIds.contains(tpl.propertyId))
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'This unit has an active lease. Template edits are only allowed when vacant; active lease changes require a tenant negotiation request.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _editTemplate(context, ref, tpl),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit Template'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CounterOfferDialog extends StatefulWidget {
  final String tenantName;
  final int initialRent;
  final bool initialSharePhone;
  const _CounterOfferDialog({
    required this.tenantName,
    required this.initialRent,
    this.initialSharePhone = false,
  });

  @override
  State<_CounterOfferDialog> createState() => _CounterOfferDialogState();
}

class _CounterOfferDialogState extends State<_CounterOfferDialog> {
  late final TextEditingController _rentCtrl;
  final _noteCtrl = TextEditingController();
  late bool _sharePhone = widget.initialSharePhone;
  String? _err;

  @override
  void initState() {
    super.initState();
    _rentCtrl = TextEditingController(text: '${widget.initialRent}');
  }

  @override
  void dispose() {
    _rentCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Counter-Offer to ${widget.tenantName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _rentCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Monthly Rent (BDT)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Terms Note',
              hintText: 'e.g. Agreed on ৳29,000/mo for 12 months',
              errorText: _err,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _sharePhone,
            onChanged: (v) => setState(() => _sharePhone = v ?? false),
            title: const Text(
              'Share my phone number with tenant',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () {
            final rentErr =
                validatePositiveBdt(_rentCtrl.text, label: 'Monthly rent');
            if (rentErr != null || _noteCtrl.text.trim().isEmpty) {
              setState(
                () => _err = rentErr ?? 'Please enter a counter-offer note.',
              );
              return;
            }
            Navigator.pop(
              context,
              (
                rent: int.parse(_rentCtrl.text.trim()),
                note: _noteCtrl.text.trim(),
                sharePhone: _sharePhone,
              ),
            );
          },
          child: const Text('Send Offer'),
        ),
      ],
    );
  }
}

class _EditTemplateDialog extends StatefulWidget {
  final OwnerLeaseTemplate template;
  const _EditTemplateDialog({required this.template});

  @override
  State<_EditTemplateDialog> createState() => _EditTemplateDialogState();
}

class _EditTemplateDialogState extends State<_EditTemplateDialog> {
  late final TextEditingController _rentCtrl;
  late final TextEditingController _depositCtrl;
  late final TextEditingController _serviceCtrl;
  late final TextEditingController _rulesCtrl;
  late int _durationMonths;
  late int _noticeDays;
  late String _paymentMethod;
  late String _paymentWindow;
  late String _tenantPreference;
  late bool _tenantPaysUtilities;
  late bool _renewalByMutualAgreement;
  String? _err;

  @override
  void initState() {
    super.initState();
    _rentCtrl = TextEditingController(text: '${widget.template.monthlyRent}');
    _depositCtrl =
        TextEditingController(text: '${widget.template.securityDeposit}');
    _serviceCtrl =
        TextEditingController(text: '${widget.template.serviceCharge}');
    _rulesCtrl = TextEditingController(text: widget.template.houseRules);
    _durationMonths = widget.template.leaseDurationMonths;
    _noticeDays = widget.template.noticeDays;
    _paymentMethod = widget.template.paymentMethod;
    _paymentWindow = widget.template.paymentWindow;
    _tenantPreference = widget.template.tenantPreference;
    _tenantPaysUtilities = widget.template.tenantPaysUtilities;
    _renewalByMutualAgreement = widget.template.renewalByMutualAgreement;
  }

  @override
  void dispose() {
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    _serviceCtrl.dispose();
    _rulesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const paymentMethods = [
      'bKash / Bank Transfer',
      'Bank Transfer',
      'Mobile Financial Service',
      'Cash Handover',
    ];
    const paymentWindows = [
      '1st to 5th',
      '1st to 7th',
      '1st to 10th',
      'Last day of month',
    ];
    const preferences = [
      'Any',
      'Family',
      'Bachelor',
      'Students',
      'Corporate',
    ];
    const durations = [1, 2, 3, 6, 12, 18, 24, 36];
    const noticeOptions = [15, 30, 60, 90];

    final effectiveMethod = paymentMethods.contains(_paymentMethod)
        ? _paymentMethod
        : paymentMethods.first;
    final effectiveWindow = paymentWindows.contains(_paymentWindow)
        ? _paymentWindow
        : paymentWindows.first;
    final effectivePreference = preferences.contains(_tenantPreference)
        ? _tenantPreference
        : preferences.first;

    return AlertDialog(
      title: Text('Edit Template • ${widget.template.propertyTitle}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _rentCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Default Monthly Rent (BDT)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _depositCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Security Deposit (BDT)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _serviceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Service Charge (BDT)',
                errorText: _err,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: durations.contains(_durationMonths)
                  ? _durationMonths
                  : 12,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Lease Duration',
                border: OutlineInputBorder(),
              ),
              items: durations
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: Text('$m ${m == 1 ? 'month' : 'months'}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _durationMonths = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: noticeOptions.contains(_noticeDays)
                  ? _noticeDays
                  : 30,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Notice Period',
                border: OutlineInputBorder(),
              ),
              items: noticeOptions
                  .map(
                    (d) => DropdownMenuItem(value: d, child: Text('$d days')),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _noticeDays = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: effectiveWindow,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Rent Payment Window',
                border: OutlineInputBorder(),
              ),
              items: paymentWindows
                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _paymentWindow = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: effectiveMethod,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Preferred Payment Method',
                border: OutlineInputBorder(),
              ),
              items: paymentMethods
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _paymentMethod = v);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: effectivePreference,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tenant Preference',
                border: OutlineInputBorder(),
              ),
              items: preferences
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _tenantPreference = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _rulesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'House Rules / Custom Clauses',
                hintText: 'e.g. No subletting; quiet hours after 11 PM',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tenant pays utilities', style: TextStyle(fontSize: 13)),
              value: _tenantPaysUtilities,
              onChanged: (v) => setState(() => _tenantPaysUtilities = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Renewal by mutual agreement',
                style: TextStyle(fontSize: 13),
              ),
              value: _renewalByMutualAgreement,
              onChanged: (v) => setState(() => _renewalByMutualAgreement = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () {
            final rErr = validatePositiveBdt(_rentCtrl.text, label: 'Rent');
            final dErr =
                validatePositiveBdt(_depositCtrl.text, label: 'Deposit');
            final sVal = int.tryParse(_serviceCtrl.text.trim());
            if (rErr != null || dErr != null || sVal == null || sVal < 0) {
              setState(
                () => _err =
                    rErr ?? dErr ?? 'Service charge must be 0 or positive.',
              );
              return;
            }
            Navigator.pop(
              context,
              widget.template.copyWith(
                monthlyRent: int.parse(_rentCtrl.text.trim()),
                securityDeposit: int.parse(_depositCtrl.text.trim()),
                serviceCharge: sVal,
                leaseDurationMonths: _durationMonths,
                noticeDays: _noticeDays,
                paymentMethod: effectiveMethod,
                paymentWindow: effectiveWindow,
                tenantPreference: effectivePreference,
                houseRules: _rulesCtrl.text.trim(),
                tenantPaysUtilities: _tenantPaysUtilities,
                renewalByMutualAgreement: _renewalByMutualAgreement,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
