import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/formatters.dart';
import '../services/storage_service.dart';
import '../theme/colors.dart';

// NEW UPDATE (Final Sync - Shared Proof Slip Viewer Dialog for Both Roles)
class PaymentProofDialog extends ConsumerStatefulWidget {
  final String title;
  final String proofBlobId;
  final String proofDescription;
  final String reference;
  final String method;
  final String propertyLabel;
  final String counterpartyLabel;
  final String counterpartyValue;
  final String typeOrMonth;
  final int amount;
  final String submittedAt;

  const PaymentProofDialog({
    super.key,
    required this.title,
    required this.proofBlobId,
    required this.proofDescription,
    required this.reference,
    required this.method,
    required this.propertyLabel,
    required this.counterpartyLabel,
    required this.counterpartyValue,
    required this.typeOrMonth,
    required this.amount,
    required this.submittedAt,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String proofBlobId,
    required String proofDescription,
    required String reference,
    required String method,
    required String propertyLabel,
    required String counterpartyLabel,
    required String counterpartyValue,
    required String typeOrMonth,
    required int amount,
    required String submittedAt,
  }) =>
      showDialog<void>(
        context: context,
        builder: (_) => PaymentProofDialog(
          title: title,
          proofBlobId: proofBlobId,
          proofDescription: proofDescription,
          reference: reference,
          method: method,
          propertyLabel: propertyLabel,
          counterpartyLabel: counterpartyLabel,
          counterpartyValue: counterpartyValue,
          typeOrMonth: typeOrMonth,
          amount: amount,
          submittedAt: submittedAt,
        ),
      );

  @override
  ConsumerState<PaymentProofDialog> createState() => _PaymentProofDialogState();
}

class _PaymentProofDialogState extends ConsumerState<PaymentProofDialog> {
  Future<Uint8List?>? _blobFuture;

  @override
  void initState() {
    super.initState();
    if (widget.proofBlobId.trim().isNotEmpty) {
      _blobFuture = ref.read(firestoreBlobStorageProvider).downloadBlob(
            collection: RentleyMediaCollection.paymentProofs,
            documentId: widget.proofBlobId.trim(),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.lightBlue.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    if (_blobFuture != null)
                      FutureBuilder<Uint8List?>(
                        future: _blobFuture,
                        builder: (context, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snap.hasError) {
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                children: [
                                  const Icon(Icons.error_outline,
                                      size: 40, color: AppColors.redAccent),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Could not load uploaded photo: ${snap.error}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppColors.redAccent,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final bytes = snap.data;
                          if (bytes != null && bytes.isNotEmpty) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 280,
                                height: 240,
                                child: InteractiveViewer(
                                  child: Image.memory(
                                    bytes,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, err, _) => Center(
                                      child: Text(
                                        'Unable to decode image ($err)',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: AppColors.redAccent,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: [
                              Icon(
                                widget.method.toLowerCase().contains('cash')
                                    ? Icons.receipt_long_outlined
                                    : Icons.photo_library_outlined,
                                size: 46,
                                color: scheme.primary,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Slip file (${widget.proofBlobId}) is no longer available.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          );
                        },
                      )
                    else
                      Icon(
                        widget.method.toLowerCase().contains('cash')
                            ? Icons.receipt_long_outlined
                            : Icons.photo_library_outlined,
                        size: 46,
                        color: scheme.primary,
                      ),
                    const SizedBox(height: 10),
                    Text(
                      widget.proofDescription,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ref: ${widget.reference.isEmpty ? 'None provided' : widget.reference}',
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    if (_blobFuture == null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'No compressed slip photo stored for this record.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Property: ${widget.propertyLabel}\n'
                '${widget.counterpartyLabel}: ${widget.counterpartyValue}\n'
                'Type / Month: ${widget.typeOrMonth}\n'
                'Amount: ${formatBdt(widget.amount)}\n'
                'Submitted: ${widget.submittedAt}',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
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
