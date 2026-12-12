import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/application_model.dart';
import '../../../../core/models/notification_model.dart';
import '../../../../core/models/property_model.dart';

abstract class TenantApplicationRepository {
  Future<PropertyModel?> resolveLeaseLinkToken(String token);
  Stream<List<RentalApplicationModel>> watchTenantApplications(String tenantId);
  Future<RentalApplicationModel> submitApplication({
    required String propertyId,
    required String tenantId,
    required String tenantName,
    required String tenantNidNumber,
    required ApplicationType type,
    int? proposedMonthlyRent,
    int? proposedDeposit,
    int? proposedDurationMonths,
    String editNote = '',
    String occupation = '',
    int? monthlyIncome,
    String householdSize = '',
    DateTime? moveInDate,
  });
  Future<void> withdrawApplication({
    required String applicationId,
    required String tenantId,
  });
}

class FirebaseTenantApplicationRepository
    implements TenantApplicationRepository {
  final FirebaseFirestore _firestore;

  FirebaseTenantApplicationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<PropertyModel?> resolveLeaseLinkToken(String token) async {
    final cleaned = token.trim();
    if (cleaned.isEmpty) return null;

    final snap = await _firestore
        .collection('properties')
        .where('leaseLinkToken', isEqualTo: cleaned)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return PropertyModel.fromMap(doc.data(), id: doc.id);
  }

  @override
  Stream<List<RentalApplicationModel>> watchTenantApplications(String tenantId) {
    return _firestore
        .collection('applications')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('createdAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RentalApplicationModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Future<RentalApplicationModel> submitApplication({
    required String propertyId,
    required String tenantId,
    required String tenantName,
    required String tenantNidNumber,
    required ApplicationType type,
    int? proposedMonthlyRent,
    int? proposedDeposit,
    int? proposedDurationMonths,
    String editNote = '',
    String occupation = '',
    int? monthlyIncome,
    String householdSize = '',
    DateTime? moveInDate,
  }) async {
    if (type == ApplicationType.editRequest && editNote.trim().isEmpty) {
      throw Exception('Please describe your requested lease edit.');
    }
    if (proposedMonthlyRent != null && proposedMonthlyRent <= 0) {
      throw Exception('Proposed monthly rent must be positive.');
    }

    return _firestore.runTransaction((tx) async {
      final propRef = _firestore.collection('properties').doc(propertyId);
      final propSnap = await tx.get(propRef);
      if (!propSnap.exists || propSnap.data() == null) {
        throw Exception('Property not found.');
      }
      final property =
          PropertyModel.fromMap(propSnap.data()!, id: propSnap.id);

      final partyError = validateDistinctParties(
        ownerId: property.ownerId,
        tenantId: tenantId,
      );
      if (partyError != null) throw Exception(partyError);

      if (property.status != PropertyStatus.available ||
          property.activeAgreementId != null) {
        throw Exception('This property is no longer available for lease.');
      }

      final now = DateTime.now();
      final appRef = _firestore.collection('applications').doc();
      final application = RentalApplicationModel(
        id: appRef.id,
        propertyId: property.id,
        ownerId: property.ownerId,
        tenantId: tenantId,
        tenantName: tenantName,
        tenantNidNumber: tenantNidNumber,
        leaseLinkToken: property.leaseLinkToken,
        type: type,
        proposedMonthlyRent: proposedMonthlyRent,
        proposedDeposit: proposedDeposit,
        proposedDurationMonths: proposedDurationMonths,
        editNote: editNote.trim(),
        occupation: occupation.trim(),
        monthlyIncome: monthlyIncome,
        householdSize: householdSize.trim(),
        moveInDate: moveInDate,
        status: ApplicationStatus.pending,
        tenantBiometricConfirmedAt: now,
        createdAt: now,
      );

      tx.set(appRef, application.toMap());

      final notifRef = _firestore.collection('notifications').doc();
      tx.set(
        notifRef,
        AppNotificationModel(
          id: notifRef.id,
          recipientUid: property.ownerId,
          type: type == ApplicationType.editRequest
              ? NotificationType.editRequest
              : NotificationType.application,
          title: type == ApplicationType.editRequest
              ? 'Lease Edit Request Received'
              : 'New Rental Application',
          body: type == ApplicationType.editRequest
              ? '$tenantName requested an edit on ${property.title}: ${editNote.trim()}'
              : '$tenantName applied for ${property.title} (${property.unitLabel}).',
          targetRoute: '/owner/leases',
          entityId: appRef.id,
          createdAt: now,
        ).toMap(),
      );

      return application;
    });
  }

  @override
  Future<void> withdrawApplication({
    required String applicationId,
    required String tenantId,
  }) async {
    await _firestore.runTransaction((tx) async {
      final ref = _firestore.collection('applications').doc(applicationId);
      final snap = await tx.get(ref);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Application not found.');
      }
      final app = RentalApplicationModel.fromMap(snap.data()!, id: snap.id);
      if (app.tenantId != tenantId) throw Exception('Unauthorized.');
      if (app.status != ApplicationStatus.pending) {
        throw Exception('Only pending applications can be withdrawn.');
      }
      tx.update(ref, {'status': ApplicationStatus.withdrawn.name});
    });
  }
}

final tenantApplicationRepositoryProvider =
    Provider<TenantApplicationRepository>((ref) {
  return FirebaseTenantApplicationRepository();
});
