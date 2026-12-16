import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/routing/app_router.dart';
// NEW UPDATE (Mini Phase 4.1 & Feedback #4 - Local + In-App Notification Reminder Trigger)
import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/colors.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../notifications/providers/notifications_providers.dart';
import '../providers/owner_reminders_providers.dart';

class OwnerRemindersScreen extends ConsumerStatefulWidget {
  const OwnerRemindersScreen({super.key});

  @override
  ConsumerState<OwnerRemindersScreen> createState() =>
      _OwnerRemindersScreenState();
}

class _OwnerRemindersScreenState extends ConsumerState<OwnerRemindersScreen> {
  String _filter = 'All';

  Future<void> _addReminder() async {
    final remindersNotifier = ref.read(ownerRemindersProvider.notifier);
    final notifNotifier = ref.read(inAppNotificationsProvider.notifier);
    final osNotif = ref.read(notificationServiceProvider);
    final item = await showDialog<OwnerReminderItem>(
      context: context,
      builder: (_) => const _AddReminderDialog(),
    );
    if (item == null) return;
    remindersNotifier.addReminder(item);
    // NEW UPDATE (Feedback #4 - Save reminder into App Notifications list BEFORE OS alert)
    notifNotifier.addNotification(
      title: 'Reminder: ${item.title}',
      body:
          '${item.category} (${item.propertyLabel}) • ${_formatDate(item.date)} at ${item.timeLabel}',
      route: AppRoutes.ownerReminders,
    );
    await osNotif.showReminderNotification(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      title: item.title,
      body: '${item.category} • Scheduled for ${_formatDate(item.date)}',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Reminder added.')),
      );
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final reminders = ref.watch(ownerRemindersProvider);
    final scheme = Theme.of(context).colorScheme;

    final visible = switch (_filter) {
      'Upcoming' => reminders.where((r) => !r.completed).toList(),
      'Completed' => reminders.where((r) => r.completed).toList(),
      _ => reminders,
    };

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text('Reminders'),
        actions: [
          IconButton(
            tooltip: 'Add Reminder',
            icon: const Icon(Icons.add_alarm_outlined),
            onPressed: _addReminder,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        onPressed: _addReminder,
        icon: const Icon(Icons.add),
        label: const Text('Add Reminder'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in const ['All', 'Upcoming', 'Completed'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            const EmptyView(
              icon: Icons.alarm_off_outlined,
              message: 'No reminders in this view.',
            )
          else
            for (final r in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Checkbox(
                      value: r.completed,
                      onChanged: (_) => ref
                          .read(ownerRemindersProvider.notifier)
                          .toggleCompleted(r.id),
                    ),
                    title: Text(
                      r.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        decoration:
                            r.completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(
                      '${r.category} • ${r.propertyLabel}\n${_formatDate(r.date)} at ${r.timeLabel}',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Delete Reminder',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => ref
                          .read(ownerRemindersProvider.notifier)
                          .deleteReminder(r.id),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _AddReminderDialog extends StatefulWidget {
  const _AddReminderDialog();

  @override
  State<_AddReminderDialog> createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends State<_AddReminderDialog> {
  final _titleCtrl = TextEditingController();
  final _propCtrl = TextEditingController();
  String _category = 'Rent Due';
  // NEW UPDATE (Feedback #6 - Reminder Date & Time Picker)
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _propCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Reminder'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'Reminder Title',
                hintText: 'e.g. Collect December Rent',
                errorText: _error,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: const [
                'Rent Due',
                'Lease Expiry',
                'Inspection',
                'Maintenance',
              ]
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _propCtrl,
              decoration: const InputDecoration(
                labelText: 'Property / Unit',
                hintText: 'e.g. Palm Residency • Flat 1C',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text('Date: ${_formatDate(_selectedDate)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time, size: 16),
                    label: Text(_selectedTime.format(context)),
                  ),
                ),
              ],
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
            final title = _titleCtrl.text.trim();
            if (title.isEmpty) {
              setState(() => _error = 'Title is required.');
              return;
            }
            Navigator.pop(
              context,
              OwnerReminderItem(
                id: 'rem-${DateTime.now().millisecondsSinceEpoch}',
                title: title,
                category: _category,
                propertyLabel: _propCtrl.text.trim().isEmpty
                    ? 'General Property'
                    : _propCtrl.text.trim(),
                details: '',
                date: _selectedDate,
                timeLabel: _selectedTime.format(context),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
