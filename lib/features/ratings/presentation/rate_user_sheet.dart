import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/auth_models.dart';
import '../../../core/models/rating_model.dart';
import '../../../core/theme/colors.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/ratings_providers.dart';

Future<void> showRateUserSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String agreementId,
  required String propertyId,
  required String toUid,
  required String targetName,
  required AccountType fromRole,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _RateUserSheet(
      agreementId: agreementId,
      propertyId: propertyId,
      toUid: toUid,
      targetName: targetName,
      fromRole: fromRole,
    ),
  );
}

class _RateUserSheet extends ConsumerStatefulWidget {
  final String agreementId;
  final String propertyId;
  final String toUid;
  final String targetName;
  final AccountType fromRole;

  const _RateUserSheet({
    required this.agreementId,
    required this.propertyId,
    required this.toUid,
    required this.targetName,
    required this.fromRole,
  });

  @override
  ConsumerState<_RateUserSheet> createState() => _RateUserSheetState();
}

class _RateUserSheetState extends ConsumerState<_RateUserSheet> {
  final _commentCtrl = TextEditingController();
  int _score = 5;
  int _facilityScore = 5;
  String? _error;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final user = ref.read(authStateProvider).value?.user;
    if (user == null) return;

    final rating = RatingModel(
      agreementId: widget.agreementId,
      propertyId: widget.propertyId,
      fromUid: user.id,
      fromName: user.fullName,
      toUid: widget.toUid,
      fromRole: widget.fromRole,
      score: _score,
      facilityScore:
          widget.fromRole == AccountType.tenant ? _facilityScore : null,
      comment: _commentCtrl.text.trim(),
      createdAt: DateTime.now(),
    );

    final err = ref.read(ratingsListProvider.notifier).submitRating(rating);
    if (err != null) {
      setState(() => _error = err);
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Review submitted for ${widget.targetName}.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTenant = widget.fromRole == AccountType.tenant;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isTenant
                  ? 'Rate Owner & Facilities'
                  : 'Rate Tenant (${widget.targetName})',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Reviewing ${widget.targetName} (1 review per agreement)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              isTenant ? 'Owner Rating' : 'Tenant Rating',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            _StarPicker(
              value: _score,
              onChanged: (v) => setState(() => _score = v),
            ),
            if (isTenant) ...[
              const SizedBox(height: 8),
              const Text(
                'Facilities & Property Condition',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              _StarPicker(
                value: _facilityScore,
                onChanged: (v) => setState(() => _facilityScore = v),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _commentCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Your Review',
                hintText: isTenant
                    ? 'Share your experience with the owner and property facilities...'
                    : 'Share your experience with this tenant (payments, unit care)...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _submit,
                child: const Text('Submit Review'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _StarPicker({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int i = 1; i <= 5; i++)
          IconButton(
            onPressed: () => onChanged(i),
            icon: Icon(
              i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
              color: i <= value ? Colors.amber : AppColors.mutedText,
              size: 32,
            ),
          ),
      ],
    );
  }
}
