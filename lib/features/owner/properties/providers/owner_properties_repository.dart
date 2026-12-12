import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/property_model.dart';
import '../../../../core/services/storage_service.dart';

abstract class OwnerPropertiesRepository {
  Stream<List<PropertyModel>> watchOwnerProperties(String ownerId);
  Future<PropertyModel> createProperty({
    required PropertyModel property,
    List<Uint8List> photoBytes = const [],
  });
  Future<void> updateProperty(PropertyModel property);
  Future<void> archiveProperty({
    required String propertyId,
    required String ownerId,
  });
}

class FirebaseOwnerPropertiesRepository implements OwnerPropertiesRepository {
  final FirebaseFirestore _firestore;
  final MediaStorageService _storage;

  FirebaseOwnerPropertiesRepository({
    FirebaseFirestore? firestore,
    required MediaStorageService storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('properties');

  @override
  Stream<List<PropertyModel>> watchOwnerProperties(String ownerId) {
    return _col
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('createdAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => PropertyModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Future<PropertyModel> createProperty({
    required PropertyModel property,
    List<Uint8List> photoBytes = const [],
  }) async {
    if (property.title.trim().isEmpty ||
        property.unitLabel.trim().isEmpty ||
        property.address.trim().isEmpty ||
        property.area.trim().isEmpty) {
      throw Exception('Title, unit, address, and area are required.');
    }
    if (property.monthlyRent <= 0) {
      throw Exception('Monthly rent must be greater than 0.');
    }
    if (property.securityDeposit < 0 || property.serviceCharge < 0) {
      throw Exception('Deposit and service charge cannot be negative.');
    }
    if (property.minDurationMonths > property.maxDurationMonths) {
      throw Exception('Minimum lease duration cannot exceed maximum duration.');
    }

    final docRef = _col.doc();
    final photoIds = <String>[];
    for (int i = 0; i < photoBytes.length; i++) {
      final photoId = '${docRef.id}_$i';
      await _storage.uploadBytes(
        category: MediaCategory.propertyPhoto,
        docId: photoId,
        bytes: photoBytes[i],
        metadata: {
          'propertyId': docRef.id,
          'ownerId': property.ownerId,
        },
      );
      photoIds.add(photoId);
    }

    final token = property.leaseLinkToken.isNotEmpty
        ? property.leaseLinkToken
        : 'rentley_${docRef.id.substring(0, 6)}_${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';

    final created = PropertyModel(
      id: docRef.id,
      ownerId: property.ownerId,
      ownerName: property.ownerName,
      title: property.title.trim(),
      unitLabel: property.unitLabel.trim(),
      floorLevel: property.floorLevel.trim(),
      description: property.description.trim(),
      address: property.address.trim(),
      area: property.area.trim(),
      bedrooms: property.bedrooms,
      bathrooms: property.bathrooms,
      balconies: property.balconies,
      sqft: property.sqft,
      amenities: property.amenities,
      photoIds: photoIds,
      monthlyRent: property.monthlyRent,
      securityDeposit: property.securityDeposit,
      serviceCharge: property.serviceCharge,
      rentDueDay: property.rentDueDay.clamp(1, 28),
      minDurationMonths: property.minDurationMonths,
      maxDurationMonths: property.maxDurationMonths,
      noticePeriodDays: property.noticePeriodDays,
      tenantPreference: property.tenantPreference,
      houseRules: property.houseRules.trim(),
      status: PropertyStatus.available,
      activeAgreementId: null,
      leaseLinkToken: token,
      availableFrom: property.availableFrom,
      createdAt: DateTime.now(),
    );

    await docRef.set(created.toMap());
    return created;
  }

  @override
  Future<void> updateProperty(PropertyModel property) async {
    await _col.doc(property.id).update(property.toMap());
  }

  @override
  Future<void> archiveProperty({
    required String propertyId,
    required String ownerId,
  }) async {
    await _firestore.runTransaction((tx) async {
      final ref = _col.doc(propertyId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Property not found.');
      }
      final current = PropertyModel.fromMap(snap.data()!, id: snap.id);
      if (current.ownerId != ownerId) {
        throw Exception('Only the property owner can archive this listing.');
      }
      if (current.status == PropertyStatus.occupied ||
          current.activeAgreementId != null) {
        throw Exception('Cannot archive a property with an active lease.');
      }
      tx.update(ref, {'status': PropertyStatus.archived.name});
    });
  }
}

final ownerPropertiesRepositoryProvider =
    Provider<OwnerPropertiesRepository>((ref) {
  return FirebaseOwnerPropertiesRepository(
    storage: ref.watch(mediaStorageServiceProvider),
  );
});
