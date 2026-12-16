import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/constants/validators.dart';
import '../../../../core/models/application_model.dart';
import '../../../../core/models/lease_review_models.dart';
import '../../../../core/models/tenant_history_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/providers/auth_providers.dart';
import '../../../notifications/providers/notifications_providers.dart';
import '../../browse_properties/providers/browse_providers.dart';
import '../../history/providers/tenant_history_providers.dart';
import '../../property_detail/providers/property_detail_providers.dart';
import '../providers/lease_review_providers.dart';

class LeaseReviewScreen extends ConsumerWidget {
  const LeaseReviewScreen({super.key});

  String _taka(num amount) => '৳${NumberFormat('#,##0').format(amount)}';

  String _maskNid(String raw) {
    final clean = raw.trim();
    if (clean.length < 8) return '1992•••••••0182';
    return '${clean.substring(0, 4)}•••••••${clean.substring(clean.length - 4)}';
  }

  // UPDATED SECTION (Feedback #4 & Phone Number Input When Sharing Phone)
  Future<void> _applyWithVerifiedNid(
      BuildContext context, WidgetRef ref, LeaseReviewData lease) async {
    final user = ref.read(authStateProvider).value?.user;
    final maskedNid = _maskNid(user?.nid?.nidNumber ?? '');
    final existingPhone = user?.phone ?? '';
    final result = await showDialog<
        ({
          String requestedMoveInMonth,
          bool sharePhoneBeforeApproval,
          String? phoneNumber,
        })>(
      context: context,
      builder: (_) => _ApplyVerifiedNidDialog(
        landlordName: lease.landlordName,
        maskedNid: maskedNid,
        initialPhone: existingPhone,
      ),
    );
    if (result == null) return;

    // Capture providers before async gaps so widget disposal never drops notifications/history.
    final authNotifier = ref.read(authStateProvider.notifier);
    final leaseNotifier = ref.read(leaseReviewProvider.notifier);
    final historyNotifier = ref.read(tenantHistoryProvider.notifier);
    final notifNotifier = ref.read(inAppNotificationsProvider.notifier);
    final osNotif = ref.read(notificationServiceProvider);
    final tenantName = user?.fullName ?? 'Tenant';
    final sharedPhone = result.phoneNumber;

    if (result.sharePhoneBeforeApproval &&
        sharedPhone != null &&
        sharedPhone.isNotEmpty &&
        sharedPhone != existingPhone) {
      await authNotifier.updatePhoneNumber(sharedPhone);
    }

    try {
      // Save to Firestore & Requested Lease BEFORE switching local LeaseReview UI to Signed
      await historyNotifier.addRequestedLease(
        RequestedLeaseItem(
          id: 'req-${lease.id}',
          propertyId: lease.id,
          propertyTitle: lease.propertyTitle,
          address: lease.zoneLabel,
          ownerId: lease.ownerId,
          landlordName: lease.landlordName,
          monthlyRent: lease.agreedMonthlyRent.round(),
          requestedAtLabel: 'Just now',
          note:
              'Applied with Verified NID ($maskedNid) — Move-in: ${result.requestedMoveInMonth}',
          status: LeaseRequestStatus.pending,
          requestedMoveInMonth: result.requestedMoveInMonth,
          sharePhoneBeforeApproval: result.sharePhoneBeforeApproval,
          messages: [
            LeaseNegotiationMessage(
              senderRole: 'tenant',
              senderName: tenantName,
              message: result.sharePhoneBeforeApproval &&
                      sharedPhone != null &&
                      sharedPhone.isNotEmpty
                  ? 'Applied with Verified NID ($maskedNid) for move-in: ${result.requestedMoveInMonth}. Phone shared: $sharedPhone'
                  : 'Applied with Verified NID ($maskedNid) for move-in: ${result.requestedMoveInMonth}.',
              timestampLabel: 'Just now',
            ),
          ],
        ),
      );
      await leaseNotifier.signAsTenant();
    } catch (e) {
      if (!context.mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Could not submit application: $msg')),
        );
      return;
    }

    // NEW UPDATE (Feedback #4 - Save to In-App Notifications BEFORE firing OS notification)
    notifNotifier.addNotification(
      title: 'Application Sent with Verified NID',
      body:
          '${lease.propertyTitle} submitted to ${lease.landlordName} (Move-in: ${result.requestedMoveInMonth}).',
      route: AppRoutes.history,
      historyTab: 2,
    );
    await osNotif.showReminderNotification(
      id: 4101,
      title: 'Application Sent with Verified NID',
      body:
          '${lease.propertyTitle} submitted to ${lease.landlordName} for review.',
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text(
              'Application sent with Verified NID. You\'ll be notified when the landlord responds.'),
        ),
      );
  }

  // UPDATED SECTION (Request Negotiation Input Support)
  // UPDATED SECTION (Mini Phase 2.1 - Requested Move-In Month)
  // UPDATED SECTION (Feedback #4 & Phone Number Input When Sharing Phone)
  Future<void> _requestNegotiation(
      BuildContext context, WidgetRef ref, LeaseReviewData lease) async {
    final existingUser = ref.read(authStateProvider).value?.user;
    final existingPhone = existingUser?.phone ?? '';
    final result = await showDialog<NegotiationRequest>(
      context: context,
      builder: (_) => _NegotiationDialog(
        landlordName: lease.landlordName,
        initialPhone: existingPhone,
      ),
    );

    if (result == null) return;
    final authNotifier = ref.read(authStateProvider.notifier);
    final leaseNotifier = ref.read(leaseReviewProvider.notifier);
    final historyNotifier = ref.read(tenantHistoryProvider.notifier);
    final notifNotifier = ref.read(inAppNotificationsProvider.notifier);
    final osNotif = ref.read(notificationServiceProvider);
    final tenantName = existingUser?.fullName ?? 'Tenant';
    final proposedLabel = result.proposedRent != null
        ? ' (Proposed ${formatBdt(result.proposedRent!)}/mo)'
        : '';
    final sharedPhone = result.phoneNumber;

    if (result.sharePhoneBeforeApproval &&
        sharedPhone != null &&
        sharedPhone.isNotEmpty &&
        sharedPhone != existingPhone) {
      await authNotifier.updatePhoneNumber(sharedPhone);
    }

    try {
      // Save to Firestore & Requested Lease BEFORE showing negotiation-sent banner
      await historyNotifier.addRequestedLease(
        RequestedLeaseItem(
          id: 'req-${lease.id}',
          propertyId: lease.id,
          propertyTitle: lease.propertyTitle,
          address: lease.zoneLabel,
          ownerId: lease.ownerId,
          landlordName: lease.landlordName,
          monthlyRent: result.proposedRent ?? lease.agreedMonthlyRent.round(),
          requestedAtLabel: 'Just now',
          note: '${result.message}$proposedLabel',
          status: LeaseRequestStatus.negotiating,
          requestedMoveInMonth: result.requestedMoveInMonth,
          sharePhoneBeforeApproval: result.sharePhoneBeforeApproval,
          messages: [
            LeaseNegotiationMessage(
              senderRole: 'tenant',
              senderName: tenantName,
              message: result.message,
              proposedRent: result.proposedRent,
              timestampLabel: 'Just now',
            ),
          ],
        ),
      );
      await leaseNotifier.requestNegotiation(
        message: result.message,
        proposedRent: result.proposedRent,
        requestedMoveInMonth: result.requestedMoveInMonth,
        sharePhoneBeforeApproval: result.sharePhoneBeforeApproval,
      );
    } catch (e) {
      if (!context.mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Could not send negotiation request: $msg')),
        );
      return;
    }
    // NEW UPDATE (Feedback #4 - Save negotiation alert to In-App Notifications)
    notifNotifier.addNotification(
      title: 'Negotiation Request Sent',
      body:
          'Sent negotiation request for ${lease.propertyTitle} to ${lease.landlordName}.',
      route: AppRoutes.history,
      historyTab: 2,
    );
    await osNotif.showReminderNotification(
      id: 4102,
      title: 'Negotiation Request Sent',
      body:
          'Sent negotiation request for ${lease.propertyTitle} to ${lease.landlordName}.',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('Negotiation request sent to ${lease.landlordName}.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(leaseReviewProvider);
    // UPDATED SECTION (Dark Mode Support & Negotiation Request)
    final negotiation = ref.watch(negotiationStatusProvider);
    final negRequest = ref.watch(negotiationRequestProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: scheme.onSurface),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.browse), // back goes to Browse
        ),
        title: Text(
          'Lease Review',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: scheme.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
      ),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.read(leaseReviewProvider.notifier).refresh(),
        ),
        data: (lease) => RefreshIndicator(
          color: AppColors.navy,
          onRefresh: () => ref.read(leaseReviewProvider.notifier).refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _StatusBanner(lease: lease),
              if (negotiation != NegotiationStatus.none) ...[
                const SizedBox(height: 12),
                _NegotiationBanner(
                  status: negotiation,
                  request: negRequest,
                  landlordName: lease.landlordName,
                  onDismiss: () => ref
                      .read(leaseReviewProvider.notifier)
                      .dismissNegotiation(),
                ),
              ],
              const SizedBox(height: 12),
              _PropertyTargetCard(lease: lease),
              const SizedBox(height: 12),
              _FinancialTiles(lease: lease, taka: _taka),
              const SizedBox(height: 24),
              _DeedHeader(lease: lease),
              const SizedBox(height: 12),
              for (final clause in lease.clauses) ...[
                _ClauseCard(clause: clause),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              _SignaturesSection(lease: lease),
              const SizedBox(height: 24),
              if (lease.status == LeaseReviewStatus.awaitingTenantSignature) ...[
                Builder(
                  builder: (context) {
                    final liveProp = ref
                        .watch(propertyDetailProvider(lease.id))
                        .valueOrNull;
                    final isUnitOccupied = liveProp?.isOccupied == true;
                    if (isUnitOccupied) {
                      final isWishlisted =
                          ref.watch(wishlistProvider).contains(lease.id);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.orange.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              '${liveProp!.contractInfo.isNotEmpty ? liveProp.contractInfo : 'On an Active Lease'} — This unit is already leased and cannot accept applications.',
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => ref
                                .read(wishlistProvider.notifier)
                                .toggle(lease.id),
                            icon: Icon(
                              isWishlisted
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isWishlisted ? Colors.red : AppColors.navy,
                            ),
                            label: Text(
                              isWishlisted
                                  ? 'Saved in Wishlist'
                                  : 'Save to Wishlist Instead',
                            ),
                          ),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (negotiation == NegotiationStatus.requested) ...[
                          _NegotiationPendingCard(
                              landlordName: lease.landlordName),
                        ] else ...[
                          // UPDATED SECTION (Mini Phase 4.1 - Apply with Verified NID CTA)
                          _SignSection(
                              onSign: () =>
                                  _applyWithVerifiedNid(context, ref, lease)),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.navy,
                                side: const BorderSide(
                                    color: AppColors.lightBlue),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              onPressed: () =>
                                  _requestNegotiation(context, ref, lease),
                              icon: const Icon(Icons.handshake_outlined),
                              label: const Text('Request Negotiation'),
                            ),
                          ),
                          // NEW UPDATE (Mini Phase 2.1 - Biometric & NID Privacy Note)
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.lightBlue.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.lightBlue
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                  color: AppColors.lightBlue,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Applying or negotiating attaches your verified badge, masked NID, and Trust Score only — your NID photos stay private until an active lease begins.',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(height: 1.35),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ] else
                const _AwaitingLandlordCard(),
              const SizedBox(height: 16),
              const _EncryptedNote(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _NegotiationBanner extends StatelessWidget {
  final NegotiationStatus status;
  final NegotiationRequest? request;
  final String landlordName;
  final VoidCallback onDismiss;
  const _NegotiationBanner(
      {required this.status,
      this.request,
      required this.landlordName,
      required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final proposed = request?.proposedRent != null
        ? ' (Proposed Rent: ${formatBdt(request!.proposedRent!)}/mo)'
        : '';
    final reqBody = request != null
        ? '"${request!.message}"$proposed — sent to $landlordName.'
        : 'Your profile and NID reference went with the request. $landlordName can edit the lease terms and send them back, or decline.';
    final (icon, color, title, body) = switch (status) {
      NegotiationStatus.requested => (
          Icons.send_outlined,
          AppColors.lightBlue,
          'Negotiation request sent',
          reqBody,
        ),
      NegotiationStatus.counterOffer => (
          Icons.edit_note_rounded,
          AppColors.greenAccent,
          'Owner updated the lease',
          '$landlordName edited the terms and sent the lease back to you. Review the new amounts, then sign — or request negotiation again.'
        ),
      NegotiationStatus.rejected => (
          Icons.cancel_outlined,
          Colors.orange,
          'Owner declined to negotiate',
          '$landlordName kept the current terms. You can sign the lease as-is, or send one more negotiation request.'
        ),
      NegotiationStatus.none => (Icons.check, AppColors.navy, '', ''),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface)),
                const SizedBox(height: 4),
                Text(body,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.4)),
              ],
            ),
          ),
          InkWell(
            onTap: onDismiss,
            child: Icon(Icons.close,
                size: 18, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _NegotiationPendingCard extends StatelessWidget {
  final String landlordName;
  const _NegotiationPendingCard({required this.landlordName});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_top_outlined,
              color: AppColors.lightBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Waiting for $landlordName to respond to your negotiation request.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.navy, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

// NEW UPDATE (Request Negotiation Input Dialog)
// UPDATED SECTION (Phone Number Input When Sharing Phone)
class _NegotiationDialog extends StatefulWidget {
  final String landlordName;
  final String initialPhone;

  const _NegotiationDialog({
    required this.landlordName,
    this.initialPhone = '',
  });

  @override
  State<_NegotiationDialog> createState() => _NegotiationDialogState();
}

class _NegotiationDialogState extends State<_NegotiationDialog> {
  final _rentCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late final TextEditingController _phoneCtrl =
      TextEditingController(text: widget.initialPhone);
  // NEW UPDATE (Mini Phase 2.1 - Requested Move-In Month selector)
  static const List<String> _moveInOptions = [
    'Immediate',
    'January 2027',
    'February 2027',
    'March 2027',
    'April 2027',
    'May 2027',
  ];
  String _selectedMoveIn = 'Immediate';
  // NEW UPDATE (Mini Phase 4.1 - Safe Phone Sharing opt-in)
  bool _sharePhone = false;
  String? _errorText;
  String? _phoneError;

  @override
  void dispose() {
    _rentCtrl.dispose();
    _noteCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request Lease Edit / Negotiation'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Describe the changes you would like ${widget.landlordName} to review (only your verified badge, masked NID, and Trust Score are shared).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedMoveIn,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Requested Move-In Month',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: _moveInOptions
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedMoveIn = val);
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rentCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Proposed Monthly Rent (BDT, optional)',
                hintText: 'e.g. 70000',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Your Desired Changes',
                hintText:
                    'Type your desired changes (e.g. reduce monthly rent by ৳ 5,000, shift due date to 5th)...',
                errorText: _errorText,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // NEW UPDATE (Mini Phase 4.1 - Optional Phone Privacy Toggle)
            // UPDATED SECTION (Phone Number Input When Sharing Phone)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _sharePhone,
              onChanged: (v) => setState(() {
                _sharePhone = v ?? false;
                _phoneError = null;
              }),
              title: const Text(
                'Share my phone number before approval (optional)',
                style: TextStyle(fontSize: 12.5),
              ),
              subtitle: Text(
                _sharePhone && widget.initialPhone.isNotEmpty
                    ? 'Saved phone: ${widget.initialPhone} (editable below)'
                    : 'If unchecked, your phone stays hidden until a lease is approved; communicate via negotiation messages.',
                style: const TextStyle(fontSize: 11),
              ),
            ),
            if (_sharePhone) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Your Phone Number',
                  hintText: 'e.g. 01712345678',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: _phoneError,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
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
            final msg = _noteCtrl.text.trim();
            String? nextNoteError;
            String? nextPhoneError;
            if (msg.isEmpty) {
              nextNoteError = 'Please type your desired changes.';
            }
            if (_sharePhone) {
              nextPhoneError = validateBdPhone(_phoneCtrl.text);
            }
            if (nextNoteError != null || nextPhoneError != null) {
              setState(() {
                _errorText = nextNoteError;
                _phoneError = nextPhoneError;
              });
              return;
            }
            final parsedRent = int.tryParse(_rentCtrl.text.trim());
            Navigator.pop(
              context,
              NegotiationRequest(
                message: msg,
                proposedRent: parsedRent,
                requestedMoveInMonth: _selectedMoveIn,
                sharePhoneBeforeApproval: _sharePhone,
                phoneNumber: _sharePhone ? normalizeBdPhone(_phoneCtrl.text) : null,
              ),
            );
          },
          child: const Text('Send Request'),
        ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final LeaseReviewData lease;
  const _StatusBanner({required this.lease});

  @override
  Widget build(BuildContext context) {
    final awaitingMe =
        lease.status == LeaseReviewStatus.awaitingTenantSignature;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: (awaitingMe ? AppColors.navy : AppColors.lightBlue)
                  .withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              awaitingMe
                  ? '● READY TO APPLY WITH VERIFIED NID'
                  : '● SENT TO LANDLORD — AWAITING RESPONSE',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: awaitingMe ? AppColors.navy : AppColors.lightBlue,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shield_outlined,
                    color: AppColors.navy, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  awaitingMe
                      ? 'Landlord ${lease.landlordName} has issued this deed for your review. Please review all legal clauses before executing.'
                      : 'You have signed this deed. It is now with ${lease.landlordName} for review of your profile and NID. You\'ll be notified of their decision.',
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.navy, fontSize: 14, height: 1.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PropertyTargetCard extends StatelessWidget {
  final LeaseReviewData lease;
  const _PropertyTargetCard({required this.lease});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.apartment_rounded,
                    color: AppColors.navy, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PROPERTY TARGET',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 11,
                          letterSpacing: 1),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lease.propertyTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      lease.zoneLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.lightBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          // NEW UPDATE (Feedback #2 - Clickable Owner Profile & Reviews on Lease)
          const Divider(height: 22),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => context.push(AppRoutes.ownerProfile(lease.ownerId)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.navy,
                    child: Text(
                      safeInitials(lease.landlordName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lease.landlordName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.navy,
                            fontSize: 13.5,
                          ),
                        ),
                        const Text(
                          'View Owner Profile, Address & Reviews',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.lightBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.navy),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinancialTiles extends StatelessWidget {
  final LeaseReviewData lease;
  final String Function(num) taka;
  const _FinancialTiles({required this.lease, required this.taka});

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, Widget value, [String? note]) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.mutedText, fontSize: 13),
                ),
                const SizedBox(height: 4),
                value,
                if (note != null)
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 11),
                  ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            tile(
              'Agreed Monthly Rent',
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${taka(lease.agreedMonthlyRent)}/mo',
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy),
                ),
              ),
            ),
            const SizedBox(width: 8),
            tile(
              'Security Deposit',
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  taka(lease.securityDeposit),
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy),
                ),
              ),
              lease.depositNote,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            tile(
              'Tenancy Duration',
              Text(
                lease.tenancyDuration,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy),
              ),
              lease.tenancyPeriod,
            ),
            const SizedBox(width: 8),
            tile(
              'Rent Payment Window',
              Text(
                lease.rentPaymentWindow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy),
              ),
              lease.rentPaymentNote,
            ),
          ],
        ),
      ],
    );
  }
}

class _DeedHeader extends StatelessWidget {
  final LeaseReviewData lease;
  const _DeedHeader({required this.lease});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.lightBlue.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.gavel_outlined,
              color: AppColors.navy, size: 24),
        ),
        const SizedBox(height: 10),
        Text(
          lease.deedTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.navy,
              letterSpacing: 0.5),
        ),
        const SizedBox(height: 6),
        Text(
          lease.deedSubtitle,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Container(width: 48, height: 2, color: AppColors.lightBlue),
      ],
    );
  }
}

class _ClauseCard extends StatelessWidget {
  final LeaseClause clause;
  const _ClauseCard({required this.clause});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${clause.number}  ',
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.navy,
                    fontSize: 15),
              ),
              Expanded(
                child: Text(
                  clause.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                      fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            clause.body,
            maxLines: 8,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: AppColors.mutedText, fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _SignaturesSection extends StatelessWidget {
  final LeaseReviewData lease;
  const _SignaturesSection({required this.lease});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'EXECUTION SIGNATURES',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 12,
                letterSpacing: 1,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          for (final sig in lease.signatures)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor:
                          AppColors.lightBlue.withOpacity(0.2),
                      child: Icon(
                        sig.role == 'Owner'
                            ? Icons.verified_outlined
                            : Icons.fingerprint,
                        color: AppColors.navy,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sig.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                                fontSize: 14),
                          ),
                          Text(
                            '${sig.role} • ${sig.methodLabel} ${sig.nidNumber}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusChip(sig),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusChip(LeaseSignature sig) {
    final signed = sig.status == SignatureStatus.signed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (signed ? AppColors.greenAccent : AppColors.lightBlue)
            .withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        signed ? '✓ SIGNED ${sig.dateLabel ?? ''}'.trim() : '⏳ AWAITING',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: signed ? AppColors.greenAccent : AppColors.lightBlue,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _SignSection extends StatelessWidget {
  final VoidCallback onSign;
  const _SignSection({required this.onSign});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.navy,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.verified_user_outlined,
              color: Colors.white, size: 38),
        ),
        const SizedBox(height: 12),
        const Text(
          'Apply with Verified NID',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.navy),
        ),
        const SizedBox(height: 6),
        const Text(
          'Submitting attaches your verified Smart NID badge, masked NID reference, and Rentley Trust Score for landlord review. Raw NID photos remain private until an active lease begins.',
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navy,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: onSign,
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Apply with Verified NID'),
          ),
        ),
      ],
    );
  }
}

// NEW UPDATE (Mini Phase 4.1 - Apply with Verified NID Confirmation Dialog)
// UPDATED SECTION (Phone Number Input When Sharing Phone)
class _ApplyVerifiedNidDialog extends StatefulWidget {
  final String landlordName;
  final String maskedNid;
  final String initialPhone;

  const _ApplyVerifiedNidDialog({
    required this.landlordName,
    required this.maskedNid,
    this.initialPhone = '',
  });

  @override
  State<_ApplyVerifiedNidDialog> createState() =>
      _ApplyVerifiedNidDialogState();
}

class _ApplyVerifiedNidDialogState extends State<_ApplyVerifiedNidDialog> {
  static const List<String> _moveInOptions = [
    'Immediate',
    'January 2027',
    'February 2027',
    'March 2027',
    'April 2027',
    'May 2027',
  ];
  late final TextEditingController _phoneCtrl =
      TextEditingController(text: widget.initialPhone);
  String _selectedMoveIn = 'Immediate';
  bool _sharePhone = false;
  String? _phoneError;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Apply with Verified NID'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.landlordName} will receive your Verified Badge, Masked NID (${widget.maskedNid}), and Trust Score.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedMoveIn,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Requested Move-In Month',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: _moveInOptions
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedMoveIn = val);
              },
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _sharePhone,
              onChanged: (v) => setState(() {
                _sharePhone = v ?? false;
                _phoneError = null;
              }),
              title: const Text(
                'Share my phone number before approval (optional)',
                style: TextStyle(fontSize: 12.5),
              ),
              subtitle: _sharePhone && widget.initialPhone.isNotEmpty
                  ? Text(
                      'Saved phone: ${widget.initialPhone} (editable below)',
                      style: const TextStyle(fontSize: 11),
                    )
                  : null,
            ),
            if (_sharePhone) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Your Phone Number',
                  hintText: 'e.g. 01712345678',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: _phoneError,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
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
            if (_sharePhone) {
              final err = validateBdPhone(_phoneCtrl.text);
              if (err != null) {
                setState(() => _phoneError = err);
                return;
              }
            }
            Navigator.pop(
              context,
              (
                requestedMoveInMonth: _selectedMoveIn,
                sharePhoneBeforeApproval: _sharePhone,
                phoneNumber:
                    _sharePhone ? normalizeBdPhone(_phoneCtrl.text) : null,
              ),
            );
          },
          child: const Text('Submit Application'),
        ),
      ],
    );
  }
}

class _AwaitingLandlordCard extends StatelessWidget {
  const _AwaitingLandlordCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.hourglass_top_outlined, color: AppColors.lightBlue),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Awaiting landlord signature. You\'ll be notified of their decision.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.navy, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}

class _EncryptedNote extends StatelessWidget {
  const _EncryptedNote();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.lock_outline, size: 16, color: AppColors.mutedText),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            '256-Bit TLS End-to-End Encrypted Verification',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
        ),
      ],
    );
  }
}