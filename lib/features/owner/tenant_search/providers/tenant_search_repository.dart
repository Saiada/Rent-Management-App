import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/auth_models.dart';

abstract class TenantSearchRepository {
  Future<AppUser?> findTenantByExactNid(String nidNumber);
}

class FirebaseTenantSearchRepository implements TenantSearchRepository {
  final FirebaseFirestore _firestore;

  FirebaseTenantSearchRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<AppUser?> findTenantByExactNid(String nidNumber) async {
    final cleaned = nidNumber.trim();
    final err = validateBdNid(cleaned);
    if (err != null) throw Exception(err);

    final snap = await _firestore
        .collection('users')
        .where('nidNumber', isEqualTo: cleaned)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return AppUser.fromJson({...doc.data(), 'id': doc.id});
  }
}

final tenantSearchRepositoryProvider = Provider<TenantSearchRepository>((ref) {
  return FirebaseTenantSearchRepository();
});
