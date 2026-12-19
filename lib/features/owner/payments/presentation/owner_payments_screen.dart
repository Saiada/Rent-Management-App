import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/services/image_compressor.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/payment_proof_dialog.dart';
import '../../leases/providers/owner_leases_providers.dart';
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
    await PaymentProofDialog.show(
      context,
      title: item.isDepositReturn
          ? 'Uploaded Deposit Return Slip'
          : 'Uploaded Payment Proof',
      proofBlobId: item.proofBlobId,
      proofDescription: item.proofDescription,
      reference: item.reference,
      method: item.method,
      propertyLabel:
          '${item.propertyTitle}${item.unitLabel.isNotEmpty ? ' (${item.unitLabel})' : ''}',
      counterpartyLabel: 'Tenant',
      counterpartyValue: item.tenantName,
      typeOrMonth: item.rentMonth,
      amount: item.amount,
      submittedAt: item.submittedAt,
    );
  }

  Future<void> _openDepositReturnSheet(
    List<OwnerActiveLease> activeLeases,
  ) async {
    if (activeLeases.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
                'No active lease available for returning a security deposit.'),
          ),
        );
      return;
    }
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReturnDepositSheet(activeLeases: activeLeases),
    );
    if (submitted == true && mounted) {
      setState(() => _selectedStatus = OwnerPaymentStatus.pending);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Deposit return slip uploaded & sent to tenant for confirmation.',
            ),
          ),
        );
    }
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
    final activeLeases =
        ref.watch(ownerLeasesProvider).valueOrNull?.activeLeases ?? const [];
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
          final incomingPending = payments
              .where((p) =>
                  !p.isDepositReturn &&
                  p.status == OwnerPaymentStatus.pending)
              .toList();
          final pendingCount = payments
              .where((p) => p.status == OwnerPaymentStatus.pending)
              .length;
          final confirmedCount = payments
              .where((p) => p.status == OwnerPaymentStatus.confirmed)
              .length;
          final rejectedCount = payments
              .where((p) => p.status == OwnerPaymentStatus.rejected)
              .length;
          final pendingTotal =
              incomingPending.fold<int>(0, (sum, p) => sum + p.amount);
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
                        '${incomingPending.length} pending',
                        style: const TextStyle(
                          color: AppColors.lightBlue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => _openDepositReturnSheet(activeLeases),
                    icon: const Icon(Icons.assignment_return_outlined, size: 18),
                    label: const Text('Return Security Deposit & Upload Slip'),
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
                          'Pending ($pendingCount)'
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
                                      p.unitLabel.isNotEmpty
                                          ? '${p.propertyTitle} • ${p.unitLabel}'
                                          : p.propertyTitle,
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
                                      color: p.isDepositReturn
                                          ? AppColors.amberAccent
                                          : scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if (p.isDepositReturn) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.navy
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Deposit Return (To Tenant)',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: (p.status ==
                                                    OwnerPaymentStatus.confirmed
                                                ? AppColors.greenAccent
                                                : p.status ==
                                                        OwnerPaymentStatus
                                                            .rejected
                                                    ? AppColors.redAccent
                                                    : Colors.orange)
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        p.status == OwnerPaymentStatus.confirmed
                                            ? 'Confirmed by Tenant ✓'
                                            : p.status ==
                                                    OwnerPaymentStatus.rejected
                                                ? 'Disputed by Tenant'
                                                : 'Awaiting Tenant Confirmation',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: p.status ==
                                                  OwnerPaymentStatus.confirmed
                                              ? AppColors.greenAccent
                                              : p.status ==
                                                      OwnerPaymentStatus
                                                          .rejected
                                                  ? AppColors.redAccent
                                                  : Colors.orange.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
                              if (!p.isDepositReturn &&
                                  p.status == OwnerPaymentStatus.pending) ...[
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

class _ReturnDepositSheet extends ConsumerStatefulWidget {
  final List<OwnerActiveLease> activeLeases;
  const _ReturnDepositSheet({required this.activeLeases});

  @override
  ConsumerState<_ReturnDepositSheet> createState() =>
      _ReturnDepositSheetState();
}

class _ReturnDepositSheetState extends ConsumerState<_ReturnDepositSheet> {
  late OwnerActiveLease _selectedLease;
  late TextEditingController _amountCtrl;
  final _refCtrl = TextEditingController();
  final _picker = ImagePicker();
  String _method = 'bKash / Nagad';
  String? _attachmentName;
  Uint8List? _attachmentBytes;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedLease = widget.activeLeases.first;
    _amountCtrl =
        TextEditingController(text: '${_selectedLease.securityDeposit}');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 55,
        maxWidth: 1200,
      );
      if (file == null) return;
      final raw = await file.readAsBytes();
      final compressed = await ImageCompressor.compressToLimit(raw);
      if (!mounted) return;
      setState(() {
        _attachmentName = file.name;
        _attachmentBytes = compressed;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not pick slip image.');
    }
  }

  Future<void> _submit() async {
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0) {
      setState(() => _error = 'Enter a valid refund amount.');
      return;
    }
    if (_attachmentName == null ||
        _attachmentBytes == null ||
        _attachmentBytes!.isEmpty) {
      setState(() => _error = 'Please upload the deposit return slip photo.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(ownerPaymentsProvider.notifier).submitDepositReturn(
            lease: _selectedLease,
            amount: amount,
            method: _method,
            paidAtLabel: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
            reference: _refCtrl.text.trim(),
            attachmentName: _attachmentName!,
            attachmentBytes: _attachmentBytes,
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Failed to upload deposit return: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 16, 18, 18 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Return Security Deposit',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<OwnerActiveLease>(
              initialValue: _selectedLease,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Active Lease & Tenant',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final l in widget.activeLeases)
                  DropdownMenuItem(
                    value: l,
                    child: Text(
                      '${l.propertyTitle} — ${l.tenantName}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _selectedLease = v;
                  _amountCtrl.text = '${v.securityDeposit}';
                });
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Deposit Refund Amount (BDT)',
                prefixText: '৳ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(
                labelText: 'Refund Method',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                    value: 'bKash / Nagad', child: Text('bKash / Nagad')),
                DropdownMenuItem(
                    value: 'Bank Transfer', child: Text('Bank Transfer')),
                DropdownMenuItem(
                    value: 'Cash Handover', child: Text('Cash Handover')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _method = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'Transaction ID / Reference (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            if (_attachmentName != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  if (_attachmentBytes != null && _attachmentBytes!.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _attachmentBytes!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$_attachmentName (${((_attachmentBytes?.length ?? 0) / 1024).toStringAsFixed(0)} KB)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: AppColors.redAccent, fontSize: 12),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Upload Slip & Send for Tenant Confirmation'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
