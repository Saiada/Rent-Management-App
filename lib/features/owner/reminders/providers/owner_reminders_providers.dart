import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/demo_account.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../auth/providers/auth_providers.dart';

final _ownerEmailProvider = Provider<String>((ref) {
  return ref.watch(authStateProvider).value?.user?.email ?? '';
});

// TODO(Phase 4 - Member 4): Persist reminders & local notifications via NotificationService
final ownerRemindersProvider =
    NotifierProvider<OwnerRemindersNotifier, List<OwnerReminderItem>>(
  OwnerRemindersNotifier.new,
);

class OwnerRemindersNotifier extends Notifier<List<OwnerReminderItem>> {
  final Map<String, List<OwnerReminderItem>> _byOwner = {};

  List<OwnerReminderItem> _defaults(String email) {
    if (!isDemoAccount(email)) return const [];
    return [
      OwnerReminderItem(
        id: 'rem-1',
        title: 'Collect December Rent',
        category: 'Rent Due',
        propertyLabel: 'Green View Residency • Flat 2B',
        details: 'Verify Samira Khan bKash transfer before 5th.',
        date: DateTime(2026, 12, 8),
        timeLabel: '10:00 AM',
      ),
      OwnerReminderItem(
        id: 'rem-2',
        title: 'Inspect Plumbing Repair',
        category: 'Maintenance',
        propertyLabel: 'Meadow Park • Flat 3A',
        details: 'Check kitchen pipeline after technician visit.',
        date: DateTime(2026, 12, 12),
        timeLabel: '03:30 PM',
      ),
      OwnerReminderItem(
        id: 'rem-3',
        title: 'Review Lease Renewal Notice',
        category: 'Lease Expiry',
        propertyLabel: 'Green View Residency • Flat 2B',
        details: 'Confirm renewal terms 60 days ahead of expiry.',
        date: DateTime(2026, 12, 1),
        timeLabel: '11:00 AM',
        completed: true,
      ),
    ];
  }

  @override
  List<OwnerReminderItem> build() {
    final email = ref.watch(_ownerEmailProvider);
    return _byOwner.putIfAbsent(email, () => _defaults(email));
  }

  void addReminder(OwnerReminderItem item) {
    final email = ref.read(_ownerEmailProvider);
    final updated = [item, ...state];
    _byOwner[email] = updated;
    state = updated;
  }

  void toggleCompleted(String id) {
    final email = ref.read(_ownerEmailProvider);
    final updated = [
      for (final r in state)
        if (r.id == id) r.copyWith(completed: !r.completed) else r,
    ];
    _byOwner[email] = updated;
    state = updated;
  }

  void deleteReminder(String id) {
    final email = ref.read(_ownerEmailProvider);
    final updated = state.where((r) => r.id != id).toList();
    _byOwner[email] = updated;
    state = updated;
  }
}
