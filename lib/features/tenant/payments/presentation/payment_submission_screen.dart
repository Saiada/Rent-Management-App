import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/formatters.dart';
import '../../../../core/models/payment_submission_models.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../providers/payment_submission_providers.dart';
import '../../../../core/models/auth_models.dart';
import '../../../auth/providers/auth_providers.dart';

class PaymentSubmissionScreen extends ConsumerStatefulWidget {
  final SubmissionMode initialMode;
  const PaymentSubmissionScreen({super.key, required this.initialMode});

  @override
  ConsumerState<PaymentSubmissionScreen> createState() =>
      _PaymentSubmissionScreenState();
}

class _PaymentSubmissionScreenState
    extends ConsumerState<PaymentSubmissionScreen> {
  late int _modeIndex; // 0 = Digital Proof, 1 = Cash Handover
  final _paidAtController = TextEditingController();
  final _transactionRefController = TextEditingController();
  final _picker = ImagePicker();
  String? _attachmentName;

  static const _modes = [
    (icon: Icons.account_balance_outlined, label: 'Digital Proof'),
    (icon: Icons.payments_outlined, label: 'Cash Handover'),
  ];

  @override
  void initState() {
    super.initState();
    _modeIndex =
        widget.initialMode == SubmissionMode.cashHandover ? 1 : 0;
  }

  @override
  void dispose() {
    _paidAtController.dispose();
    _transactionRefController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file != null) setState(() => _attachmentName = file.name);
    } catch (_) {
      _snack('Could not pick image on this device.');
    }
  }

  Future<void> _submit() async {
    // Payment slip / photo is mandatory
    if (_attachmentName == null) {
      _snack('Please attach your payment slip or screenshot before submitting.');
      return;
    }

    final paidAtText = _paidAtController.text.trim();
    final txnText = _transactionRefController.text.trim();

    final notifier = ref.read(paymentSubmissionProvider.notifier);
    if (_modeIndex == 0) {
      await notifier.submitDigitalProof(
        paidAtLabel: paidAtText.isEmpty ? '—' : paidAtText,
        transactionRef: txnText.isEmpty ? null : txnText,
        attachmentName: _attachmentName,
      );
    } else {
      await notifier.submitCashHandover(
        paidAtLabel: paidAtText.isEmpty ? '—' : paidAtText,
        transactionRef: txnText.isEmpty ? null : txnText,
        attachmentName: _attachmentName,
      );
    }
    final error = ref.read(paymentSubmissionProvider).error;
    if (!mounted) return;
    if (error != null) {
      _snack('Submission failed. Please try again.');
    } else {
      _snack(_modeIndex == 0
          ? 'Proof submitted. The owner has been notified for review.'
          : 'Cash handover logged. The owner has been notified to confirm receipt.');
      _paidAtController.clear();
      _transactionRefController.clear();
      setState(() => _attachmentName = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(paymentSubmissionProvider);

    if (state.hasError && !state.hasValue) {
      return Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: ErrorView(
          message: state.error.toString(),
          onRetry: () =>
              ref.read(paymentSubmissionProvider.notifier).refresh(),
        ),
      );
    }
    if (!state.hasValue) {
      return const Scaffold(
        backgroundColor: AppColors.pageBackground,
        body: LoadingView(),
      );
    }

    final data = state.value!;
    final isCash = _modeIndex == 1;
    // UPDATED SECTION (Dark Mode Support & Clean Empty Invoice State)
    final hasInvoice = data.invoice != null && data.invoice!.totalPayable > 0;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Row(
          children: [
            AppLogo(size: 36),
            SizedBox(width: 8),
            Flexible(child: _TenantModeChip()),
          ],
        ),
        actions: [
          // UPDATED SECTION (Working Notifications & Profile Avatar Buttons)
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              smallSize: 8,
              child: Icon(Icons.notifications_outlined,
                  color: scheme.onSurface),
            ),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.go(AppRoutes.profile),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.lightBlue.withValues(alpha: 0.25),
                child: Text(
                  safeInitials(
                    ref.watch(authStateProvider).value?.user?.fullName ?? 'T',
                  ),
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.navy,
        onRefresh: () =>
            ref.read(paymentSubmissionProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (hasInvoice)
              _InvoiceCard(invoice: data.invoice!, taka: _taka)
            // NEW UPDATE (Empty Rent Invoice State)
            else ...[
              const EmptyView(
                message:
                    'No active rent invoice yet. Once your lease is active, your monthly rent due and proof upload will appear here.',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => context.go(AppRoutes.browse),
                icon: const Icon(Icons.search_rounded),
                label: const Text('Browse Available Properties'),
              ),
            ],
            if (!hasInvoice) ...[
              const SizedBox(height: 24),
            ] else ...[
            const SizedBox(height: 20),
            if (data.invoice != null) ...[
              _ModeSelector(
                modes: _modes,
                selectedIndex: _modeIndex,
                onSelected: (i) => setState(() => _modeIndex = i),
              ),
              const SizedBox(height: 12),
              _SubmissionCard(
                isCash: isCash,
                attachmentName: _attachmentName,
                paidAtController: _paidAtController,
                transactionRefController: _transactionRefController,
                isSubmitting: state.isLoading,
                onPickImage: _pickImage,
                onRemoveAttachment: () =>
                    setState(() => _attachmentName = null),
                onSubmit: _submit,
              ),
              const SizedBox(height: 20),
            ],
              _RecordsSection(
                records: data.records,
                isProcessing: state.isLoading,
                onSimulateOwner: ref
                    .read(paymentSubmissionProvider.notifier)
                    .simulateOwnerDecision,
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  String _taka(num amount) => '৳${NumberFormat('#,##0').format(amount)}';
}

class _TenantModeChip extends StatelessWidget {
  const _TenantModeChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'TENANT MODE',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.navy,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final RentInvoice invoice;
  final String Function(num) taka;
  const _InvoiceCard({required this.invoice, required this.taka});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: const Border(
          left: BorderSide(color: AppColors.lightBlue, width: 4),
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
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
                      'Rent Invoice for ${invoice.monthLabel}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.apartment_rounded,
                            size: 16, color: AppColors.mutedText),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            invoice.propertyTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Total Payable',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.mutedText, fontSize: 12)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      taka(invoice.totalPayable),
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.person_outline,
                  size: 16, color: AppColors.mutedText),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  invoice.landlordName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 13),
                ),
              ),
              const Icon(Icons.schedule,
                  size: 16, color: AppColors.mutedText),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Due by ${invoice.dueByLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.mutedText, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final List<({IconData icon, String label})> modes;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  const _ModeSelector(
      {required this.modes,
      required this.selectedIndex,
      required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text('Choose Submission Mode',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.lightBlue.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              for (var i = 0; i < modes.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => onSelected(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selectedIndex == i
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: selectedIndex == i
                            ? [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 6)
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(modes[i].icon,
                              size: 20,
                              color: selectedIndex == i
                                  ? AppColors.navy
                                  : AppColors.mutedText),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              modes[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: selectedIndex == i
                                    ? AppColors.navy
                                    : AppColors.mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  final bool isCash;
  final String? attachmentName;
  final TextEditingController paidAtController;
  final TextEditingController transactionRefController;
  final bool isSubmitting;
  final Future<void> Function(ImageSource source) onPickImage;
  final VoidCallback onRemoveAttachment;
  final VoidCallback onSubmit;

  const _SubmissionCard({
    required this.isCash,
    required this.attachmentName,
    required this.paidAtController,
    required this.transactionRefController,
    required this.isSubmitting,
    required this.onPickImage,
    required this.onRemoveAttachment,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  isCash ? 'Option 2: Cash Handover' : 'Option 1: Digital Bank / MFS',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.navy),
                ),
              ),
              if (!isCash)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Recommended',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.lightBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isCash
                ? 'Hand the cash to the owner, then log it here with a mandatory payment photo. The owner confirms receipt on their side.'
                : 'Paid via Bank Transfer (EFT/NPSB), bKash, or Nagad',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
          const SizedBox(height: 14),
          const Text('Payment Slip / Photo (Required)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                  fontSize: 14)),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _pickButton(
                          icon: Icons.camera_alt_outlined,
                          label: 'Take Photo',
                          onTap: () => onPickImage(ImageSource.camera)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _pickButton(
                          icon: Icons.upload_file_outlined,
                          label: 'Browse Gallery',
                          onTap: () => onPickImage(ImageSource.gallery)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Required — attach a payment slip, receipt, or handover photo',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.mutedText, fontSize: 12)),
              ],
            ),
          ),
          if (attachmentName != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.lightBlue.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.image_outlined,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attachmentName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                              fontSize: 13),
                        ),
                        const Text('Attached (Required)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppColors.lightBlue,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        size: 18, color: AppColors.mutedText),
                    onPressed: onRemoveAttachment,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text('Payment Date & Time (Optional)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                  fontSize: 14)),
          const SizedBox(height: 6),
          TextField(
            controller: paidAtController,
            decoration: _fieldDecoration(
                hint: 'Optional — e.g. 01 May 2025, 11:30 AM',
                icon: Icons.schedule_outlined),
          ),
          const SizedBox(height: 12),
          const Text('Transaction ID / Ref No. (Optional)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                  fontSize: 14)),
          const SizedBox(height: 6),
          TextField(
            controller: transactionRefController,
            decoration: _fieldDecoration(
                hint: isCash
                    ? 'Optional — e.g. CTX9948201'
                    : 'Optional — e.g. CTX9948201 or bKash TrxID',
                icon: Icons.tag_outlined),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: isSubmitting ? null : onSubmit,
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            isCash
                                ? 'Submit Cash Handover for Owner Verification'
                                : 'Submit Proof for Owner Verification',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickButton(
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.lightBlue.withOpacity(0.5), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppColors.navy),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
      {required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.mutedText, fontSize: 14),
      prefixIcon: Icon(icon, size: 20, color: AppColors.mutedText),
      filled: true,
      fillColor: AppColors.pageBackground,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _RecordsSection extends StatelessWidget {
  final List<PaymentRecord> records;
  final bool isProcessing;
  final VoidCallback onSimulateOwner;
  const _RecordsSection(
      {required this.records,
      required this.isProcessing,
      required this.onSimulateOwner});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Payment Records',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.navy)),
        const SizedBox(height: 12),
        if (records.isEmpty)
          const EmptyView(
              message: 'No payment records yet. Submit proof or a '
                  'cash handover to start your ledger.')
        else
          for (final record in records)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        record.mode == SubmissionMode.digitalProof
                            ? Icons.receipt_long_outlined
                            : Icons.payments_outlined,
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
                            record.amountLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.navy,
                                fontSize: 14),
                          ),
                          Text(
                            '${record.mode == SubmissionMode.digitalProof ? 'Digital Proof' : 'Cash Handover'} • ${record.submittedAtLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.mutedText, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusChip(record.status),
                  ],
                ),
              ),
            ),
        if (records.any((r) =>
            r.status == PaymentRecordStatus.pendingApproval)) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: isProcessing ? null : onSimulateOwner,
              icon: const Icon(Icons.touch_app_outlined, size: 16),
              label: const Text('Demo: owner approves',
                  style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _statusChip(PaymentRecordStatus status) {
    final (label, color) = switch (status) {
      PaymentRecordStatus.pendingApproval => ('PENDING', AppColors.lightBlue),
      PaymentRecordStatus.approved => ('APPROVED', AppColors.greenAccent),
      PaymentRecordStatus.cashConfirmed => ('CASH CONFIRMED', AppColors.greenAccent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            color: color, fontWeight: FontWeight.bold, fontSize: 10),
      ),
    );
  }
}