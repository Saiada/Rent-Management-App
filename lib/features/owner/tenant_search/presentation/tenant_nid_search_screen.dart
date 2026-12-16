import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/theme/colors.dart';
import '../providers/tenant_search_providers.dart';
import 'owner_tenant_profile_screen.dart';

class TenantNidSearchScreen extends ConsumerStatefulWidget {
  const TenantNidSearchScreen({super.key});

  @override
  ConsumerState<TenantNidSearchScreen> createState() =>
      _TenantNidSearchScreenState();
}

class _TenantNidSearchScreenState
    extends ConsumerState<TenantNidSearchScreen> {
  final _nidCtrl = TextEditingController();
  String? _validationError;
  String _submittedNid = '';

  @override
  void initState() {
    super.initState();
    _submittedNid = ref.read(ownerTenantSearchQueryProvider);
    _nidCtrl.text = _submittedNid;
  }

  @override
  void dispose() {
    _nidCtrl.dispose();
    super.dispose();
  }

  void _search([String? preset]) {
    if (preset != null) {
      _nidCtrl.text = preset;
    }
    final digits = _nidCtrl.text.replaceAll(RegExp(r'\D'), '');
    final err = validateBdNid(digits);
    setState(() {
      _validationError = err;
      _submittedNid = err == null ? digits : '';
    });
    if (err == null) {
      ref.read(ownerTenantSearchQueryProvider.notifier).state = digits;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resultAsync = _submittedNid.isEmpty
        ? null
        : ref.watch(ownerTenantNidLookupProvider(_submittedNid));

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: const Text('Search Tenant by NID'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Verify a prospective tenant by exact 10, 13, or 17 digit Bangladesh NID before sending a lease.',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nidCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Tenant NID / Smart Card Number',
              hintText: 'e.g. 19922695847000182',
              errorText: _validationError,
              prefixIcon: const Icon(Icons.badge_outlined),
              suffixIcon: _nidCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _nidCtrl.clear();
                        ref
                            .read(ownerTenantSearchQueryProvider.notifier)
                            .state = '';
                        setState(() {
                          _validationError = null;
                          _submittedNid = '';
                        });
                      },
                    )
                  : null,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () => _search(),
              icon: const Icon(Icons.search),
              label: const Text('Lookup Verified Tenant'),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                label: const Text('Demo: 19922695847000182'),
                onPressed: () => _search('19922695847000182'),
              ),
              ActionChip(
                label: const Text('Demo: 19951234567890123'),
                onPressed: () => _search('19951234567890123'),
              ),
              ActionChip(
                label: const Text('Demo: 1234567890'),
                onPressed: () => _search('1234567890'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (resultAsync != null)
            resultAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Text(err.toString()),
              data: (tenant) {
                if (tenant == null) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No Rentley tenant profile found matching NID $_submittedNid.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  );
                }
                return TenantTrustProfileView(tenant: tenant);
              },
            ),
        ],
      ),
    );
  }
}
