import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../widgets/owner_app_bar.dart';
import '../providers/owner_payments_providers.dart';

class OwnerPaymentsScreen extends ConsumerStatefulWidget {
  const OwnerPaymentsScreen({super.key});

  @override
  ConsumerState<OwnerPaymentsScreen> createState() =>
      _OwnerPaymentsScreenState();
}

class _OwnerPaymentsScreenState extends ConsumerState<OwnerPaymentsScreen> {
  OwnerPaymentStatus _selectedStatus = OwnerPaymentStatus.pending;

  Future<void> _confirmPayment(OwnerPaymentItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm payment?'),
        content: Text(
          'Confirm ${formatBdt(item.amount)} from ${item.tenantName} for ${item.rentMonth}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.greenAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(ownerPaymentsProvider.notifier).confirmPayment(item.id);
    if (!mounted) return;
    setState(() => _selectedStatus = OwnerPaymentStatus.confirmed);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Payment confirmed successfully.')),
      );
  }

  Future<void> _viewProof(OwnerPaymentItem item) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _PaymentProofPreviewDialog(item: item),
    );
  }

  Future<void> _rejectPayment(OwnerPaymentItem item) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectPaymentDialog(tenantName: item.tenantName),
    );
    if (reason == null || !mounted) return;
    await ref
        .read(ownerPaymentsProvider.notifier)
        .rejectPayment(item.id, reason);
    if (!mounted) return;
    setState(() => _selectedStatus = OwnerPaymentStatus.rejected);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Payment rejected. Tenant can re-upload proof.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ownerPaymentsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const OwnerAppBar(title: 'Payment Verification'),
      body: state.when(
        loading: () => const LoadingView(),
        error: (err, _) => ErrorView(
          message: err.toString(),
          onRetry: () => ref.read(ownerPaymentsProvider.notifier).refresh(),
        ),
        data: (payments) {
          final pendingList = payments
              .where((p) => p.status == OwnerPaymentStatus.pending)
              .toList();
          final confirmedCount = payments
              .where((p) => p.status == OwnerPaymentStatus.confirmed)
              .length;
          final rejectedCount = payments
              .where((p) => p.status == OwnerPaymentStatus.rejected)
              .length;
          final pendingTotal =
              pendingList.fold<int>(0, (sum, p) => sum + p.amount);
          final visible =
              payments.where((p) => p.status == _selectedStatus).toList();

          return RefreshIndicator(
            color: AppColors.navy,
            onRefresh: () =>
                ref.read(ownerPaymentsProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        color: Colors.white,
                        size: 30,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'AWAITING VERIFICATION',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatBdt(pendingTotal),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${pendingList.length} pending',
                        style: const TextStyle(
                          color: AppColors.lightBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in [
                        (
                          OwnerPaymentStatus.pending,
                          'Pending (${pendingList.length})'
                        ),
                        (
                          OwnerPaymentStatus.confirmed,
                          'Confirmed ($confirmedCount)'
                        ),
                        (
                          OwnerPaymentStatus.rejected,
                          'Rejected ($rejectedCount)'
                        ),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(entry.$2),
                            selected: _selectedStatus == entry.$1,
                            onSelected: (_) =>
                                setState(() => _selectedStatus = entry.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (visible.isEmpty)
                  const EmptyView(
                    icon: Icons.payments_outlined,
                    message: 'No payments in this status.',
                  )
                else
                  for (final p in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${p.propertyTitle} • ${p.unitLabel}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    formatBdt(p.amount),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${p.tenantName} • ${p.rentMonth} • ${p.method}',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${p.proofDescription} (${p.reference}) • ${p.submittedAt}',
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 10),
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _viewProof(p),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.lightBlue
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.lightBlue
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.image_outlined,
                                        color: scheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'View Uploaded Proof • ${p.reference}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.open_in_new,
                                        color: scheme.primary,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (p.rejectionReason.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Rejection reason: ${p.rejectionReason}',
                                  style: const TextStyle(
                                    color: AppColors.redAccent,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                              if (p.status == OwnerPaymentStatus.pending) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.redAccent,
                                          side: const BorderSide(
                                            color: AppColors.redAccent,
                                          ),
                                        ),
                                        onPressed: () => _rejectPayment(p),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              AppColors.greenAccent,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () => _confirmPayment(p),
                                        child: const Text('Confirm'),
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
            ),
          );
        },
      ),
    );
  }
}

class _RejectPaymentDialog extends StatefulWidget {
  final String tenantName;
  const _RejectPaymentDialog({required this.tenantName});

  @override
  State<_RejectPaymentDialog> createState() => _RejectPaymentDialogState();
}

class _RejectPaymentDialogState extends State<_RejectPaymentDialog> {
  final _reasonCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject payment proof?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Explain why ${widget.tenantName}\'s proof is rejected:'),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Write rejection reason...',
              errorText: _error,
              border: const OutlineInputBorder(),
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
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.redAccent,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            final reason = _reasonCtrl.text.trim();
            if (reason.isEmpty) {
              setState(() => _error = 'Please enter a rejection reason.');
              return;
            }
            Navigator.pop(context, reason);
          },
          child: const Text('Reject Proof'),
        ),
      ],
    );
  }
}

class _PaymentProofPreviewDialog extends StatelessWidget {
  final OwnerPaymentItem item;
  const _PaymentProofPreviewDialog({required this.item});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Uploaded Payment Proof'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.navy.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.lightBlue.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    item.method.toLowerCase().contains('cash')
                        ? Icons.receipt_long_outlined
                        : Icons.photo_library_outlined,
                    size: 46,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.proofDescription,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ref: ${item.reference}',
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Live compressed slip image loads from Firestore Blob storage in Phase 3/4.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Property: ${item.propertyTitle} (${item.unitLabel})\nTenant: ${item.tenantName}\nMonth: ${item.rentMonth}\nAmount: ${formatBdt(item.amount)}\nSubmitted: ${item.submittedAt}',
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
