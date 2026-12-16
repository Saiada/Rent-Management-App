import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/owner_workspace_models.dart';
import '../../../../core/theme/colors.dart';
import '../../leases/providers/owner_leases_providers.dart';
import '../providers/owner_properties_providers.dart';

class AddPropertyScreen extends ConsumerStatefulWidget {
  const AddPropertyScreen({super.key});

  @override
  ConsumerState<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends ConsumerState<AddPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _unitCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _sqftCtrl = TextEditingController(text: '1400');
  final _rentCtrl = TextEditingController();
  final _depositCtrl = TextEditingController();
  final _serviceCtrl = TextEditingController(text: '2000');
  final _rulesCtrl = TextEditingController();

  int _bedrooms = 3;
  int _bathrooms = 2;
  int _balconies = 2;
  String _minLease = '12 months';
  String _noticePeriod = '2 months';
  String _tenantPref = 'Any';
  bool _saving = false;

  final Map<String, bool> _amenities = {
    'Generator Backup': true,
    'Lift / Elevator': true,
    '24/7 Security Guard': true,
    'CCTV Coverage': true,
    'Car Parking': false,
  };

  @override
  void dispose() {
    _titleCtrl.dispose();
    _unitCtrl.dispose();
    _addressCtrl.dispose();
    _areaCtrl.dispose();
    _sqftCtrl.dispose();
    _rentCtrl.dispose();
    _depositCtrl.dispose();
    _serviceCtrl.dispose();
    _rulesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final idSuffix = DateTime.now().millisecondsSinceEpoch % 100000;
    final cleanSlug = _titleCtrl.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final token = '$cleanSlug-$idSuffix';

    final newProperty = OwnerPropertyItem(
      id: 'prop-$idSuffix',
      title: _titleCtrl.text.trim(),
      unitLabel: _unitCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      area: _areaCtrl.text.trim(),
      bedrooms: _bedrooms,
      bathrooms: _bathrooms,
      balconies: _balconies,
      sqft: int.tryParse(_sqftCtrl.text.trim()) ?? 1400,
      monthlyRent: int.parse(_rentCtrl.text.trim()),
      securityDeposit: int.parse(_depositCtrl.text.trim()),
      serviceCharge: int.tryParse(_serviceCtrl.text.trim()) ?? 0,
      amenities: _amenities.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toList(),
      minLeaseDuration: _minLease,
      noticePeriod: _noticePeriod,
      tenantPreference: _tenantPref,
      houseRules: _rulesCtrl.text.trim(),
      occupied: false,
      statusNote: 'Ready to Share',
      leaseLinkToken: token,
    );

    // NEW UPDATE (Mini Phase 2.1 & 3.2 - Auto-Create & Sync Editable Lease Template to Firestore)
    final leaseMonths =
        int.tryParse(_minLease.split(' ').first) ?? 12;
    final noticeMonths =
        int.tryParse(_noticePeriod.split(' ').first) ?? 2;
    final initialTemplate = OwnerLeaseTemplate(
      id: 'tpl-${newProperty.id}',
      propertyId: newProperty.id,
      propertyTitle: '${newProperty.title} ${newProperty.unitLabel}',
      propertyAddress: newProperty.address,
      monthlyRent: newProperty.monthlyRent,
      securityDeposit: newProperty.securityDeposit,
      serviceCharge: newProperty.serviceCharge,
      leaseDurationMonths: leaseMonths,
      noticeDays: noticeMonths * 30,
      paymentMethod: 'bKash / Bank Transfer',
      tenantPaysUtilities: true,
      renewalByMutualAgreement: true,
    );

    await ref
        .read(ownerPropertiesProvider.notifier)
        .addProperty(newProperty, template: initialTemplate);
    await ref.read(ownerLeasesProvider.notifier).addTemplate(initialTemplate);
    if (!mounted) return;
    setState(() => _saving = false);

    Clipboard.setData(ClipboardData(text: newProperty.leaseDeepLink))
        .catchError((_) {});
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Property Added & Link Ready'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${newProperty.title} (${newProperty.unitLabel}) is now live.'),
            const SizedBox(height: 10),
            const Text('Shareable Lease Link (copied):'),
            const SizedBox(height: 4),
            Text(
              newProperty.leaseDeepLink,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text('Add Property'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Property & Unit Details',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Building / Property Name',
                hintText: 'e.g. Emerald Park',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Property name required.' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Unit / Flat',
                      hintText: 'e.g. Flat 4B',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Unit required.' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _areaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Area',
                      hintText: 'e.g. Dhanmondi',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Area required.' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              decoration: const InputDecoration(
                labelText: 'Street Address',
                hintText: 'e.g. Road 8A, Dhanmondi, Dhaka',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Address required.' : null,
            ),
            const SizedBox(height: 16),
            _CounterRow(
              label: 'Bedrooms',
              value: _bedrooms,
              onChanged: (v) => setState(() => _bedrooms = v),
            ),
            _CounterRow(
              label: 'Bathrooms',
              value: _bathrooms,
              onChanged: (v) => setState(() => _bathrooms = v),
            ),
            _CounterRow(
              label: 'Balconies',
              value: _balconies,
              min: 0,
              onChanged: (v) => setState(() => _balconies = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sqftCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Floor Space (SQFT)',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  validatePositiveBdt(v, label: 'Floor space'),
            ),
            const SizedBox(height: 20),
            Text(
              'Rent & Default Lease Terms',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _rentCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Monthly Rent (BDT)',
                      hintText: 'e.g. 42000',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        validatePositiveBdt(v, label: 'Monthly rent'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _depositCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Security Deposit (BDT)',
                      hintText: 'e.g. 84000',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        validatePositiveBdt(v, label: 'Security deposit'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _serviceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Monthly Service Charge (BDT)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final entry in _amenities.entries)
                  FilterChip(
                    label: Text(entry.key),
                    selected: entry.value,
                    onSelected: (v) =>
                        setState(() => _amenities[entry.key] = v),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _minLease,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Minimum Lease Duration',
                border: OutlineInputBorder(),
              ),
              items: const ['6 months', '12 months', '18 months', '24 months']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _minLease = v);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _noticePeriod,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Notice Period',
                      border: OutlineInputBorder(),
                    ),
                    items: const ['1 month', '2 months', '3 months']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _noticePeriod = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _tenantPref,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tenant Preference',
                      border: OutlineInputBorder(),
                    ),
                    items: const ['Any', 'Family', 'Bachelor']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _tenantPref = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _rulesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'House Rules (optional)',
                hintText: 'e.g. No subletting; maintain quiet hours after 11 PM',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: const Text('Save Property & Generate Lease Link'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _CounterRow extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final ValueChanged<int> onChanged;

  const _CounterRow({
    required this.label,
    required this.value,
    this.min = 1,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          IconButton(
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
          IconButton(
            onPressed: value < 10 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
