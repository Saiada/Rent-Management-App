import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/validators.dart';
import '../../../../core/models/agreement_model.dart';
import '../../../../core/models/application_model.dart';
import '../../../../core/models/notification_model.dart';
import '../../../../core/models/property_model.dart';

abstract class OwnerLeaseRepository {
  Stream<List<RentalApplicationModel>> watchOwnerApplications(String ownerId);
  Stream<List<RentalAgreementModel>> watchOwnerAgreements(String ownerId);
  Future<RentalAgreementModel> approveApplicationAndActivateAgreement({
    required String applicationId,
    required String ownerId,
    required String ownerName,
    String ownerAuthMethod = 'biometric',
  });
  Future<void> rejectApplication({
    required String applicationId,
    required String ownerId,
    required String reason,
  });
  Future<void> terminateOrCompleteAgreement({
    required String agreementId,
    required String ownerId,
    required AgreementStatus newStatus,
  });
}

class FirebaseOwnerLeaseRepository implements OwnerLeaseRepository {
  final FirebaseFirestore _firestore;

  FirebaseOwnerLeaseRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<RentalApplicationModel>> watchOwnerApplications(String ownerId) {
    return _firestore
        .collection('applications')
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('createdAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RentalApplicationModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Stream<List<RentalAgreementModel>> watchOwnerAgreements(String ownerId) {
    return _firestore
        .collection('agreements')
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('createdAtMillis', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RentalAgreementModel.fromMap(d.data(), id: d.id))
              .toList(),
        );
  }

  @override
  Future<RentalAgreementModel> approveApplicationAndActivateAgreement({
    required String applicationId,
    required String ownerId,
    required String ownerName,
    String ownerAuthMethod = 'biometric',
  }) async {
    return _firestore.runTransaction((tx) async {
      final appRef = _firestore.collection('applications').doc(applicationId);
      final appSnap = await tx.get(appRef);
      if (!appSnap.exists || appSnap.data() == null) {
        throw Exception('Application not found.');
      }
      final application =
          RentalApplicationModel.fromMap(appSnap.data()!, id: appSnap.id);

      if (application.ownerId != ownerId) {
        throw Exception('Unauthorized: only the property owner can approve.');
      }
      if (application.status != ApplicationStatus.pending) {
        throw Exception('This application has already been processed.');
      }

      final partyError = validateDistinctParties(
        ownerId: ownerId,
        tenantId: application.tenantId,
      );
      if (partyError != null) throw Exception(partyError);

      final propRef =
          _firestore.collection('properties').doc(application.propertyId);
      final propSnap = await tx.get(propRef);
      if (!propSnap.exists || propSnap.data() == null) {
        throw Exception('Property not found.');
      }
      final property =
          PropertyModel.fromMap(propSnap.data()!, id: propSnap.id);

      if (property.ownerId != ownerId) {
        throw Exception('Property ownership mismatch.');
      }
      if (property.status != PropertyStatus.available ||
          property.activeAgreementId != null) {
        throw Exception(
          'Property already has an active lease or is unavailable.',
        );
      }

      final isEdited = application.type == ApplicationType.editRequest;
      final finalRent =
          (isEdited && (application.proposedMonthlyRent ?? 0) > 0)
              ? application.proposedMonthlyRent!
              : property.monthlyRent;
      final finalDeposit = (isEdited && (application.proposedDeposit ?? -1) >= 0)
          ? application.proposedDeposit!
          : property.securityDeposit;
      final finalDuration =
          (isEdited && (application.proposedDurationMonths ?? 0) > 0)
              ? application.proposedDurationMonths!
              : property.minDurationMonths;

      final now = DateTime.now();
      final startDate = application.moveInDate ?? now;
      final endDate = DateTime(
        startDate.year,
        startDate.month + finalDuration,
        startDate.day,
      );

      final agrRef = _firestore.collection('agreements').doc();
      final agreement = RentalAgreementModel(
        id: agrRef.id,
        propertyId: property.id,
        propertyTitle: property.title,
        unitLabel: property.unitLabel,
        ownerId: ownerId,
        ownerName: ownerName,
        tenantId: application.tenantId,
        tenantName: application.tenantName,
        applicationId: application.id,
        monthlyRent: finalRent,
        securityDeposit: finalDeposit,
        serviceCharge: property.serviceCharge,
        rentDueDay: property.rentDueDay,
        durationMonths: finalDuration,
        startDate: startDate,
        endDate: endDate,
        noticePeriodDays: property.noticePeriodDays,
        terms: property.houseRules.isEmpty ? const [] : [property.houseRules],
        status: AgreementStatus.active,
        tenantConfirmedAt: application.tenantBiometricConfirmedAt ?? now,
        tenantAuthMethod: 'biometric',
        ownerConfirmedAt: now,
        ownerAuthMethod: ownerAuthMethod,
        wasEditedFromRequest: isEdited,
        createdAt: now,
      );

      tx.set(agrRef, agreement.toMap());
      tx.update(propRef, {
        'status': PropertyStatus.occupied.name,
        'activeAgreementId': agrRef.id,
      });
      tx.update(appRef, {
        'status': ApplicationStatus.approved.name,
        'agreementId': agrRef.id,
        'ownerDecisionAtMillis': now.millisecondsSinceEpoch,
      });

      final notifRef = _firestore.collection('notifications').doc();
      final notif = AppNotificationModel(
        id: notifRef.id,
        recipientUid: application.tenantId,
        type: NotificationType.agreement,
        title: 'Rental Agreement Confirmed',
        body: isEdited
            ? '$ownerName approved your edit request and activated the lease for ${property.title}.'
            : '$ownerName confirmed your rental agreement for ${property.title}.',
        targetRoute: '/tenant/history',
        entityId: agrRef.id,
        createdAt: now,
      );
      tx.set(notifRef, notif.toMap());

      return agreement;
    });
  }

  @override
  Future<void> rejectApplication({
    required String applicationId,
    required String ownerId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw Exception('Please provide a rejection reason.');
    }

    await _firestore.runTransaction((tx) async {
      final appRef = _firestore.collection('applications').doc(applicationId);
      final snap = await tx.get(appRef);
      if (!snap.exists || snap.data() == null) {
        throw Exception('Application not found.');
      }
      final application =
          RentalApplicationModel.fromMap(snap.data()!, id: snap.id);
      if (application.ownerId != ownerId) {
        throw Exception('Unauthorized.');
      }
      if (application.status != ApplicationStatus.pending) {
        throw Exception('Application has already been decided.');
      }
      final now = DateTime.now();
      tx.update(appRef, {
        'status': ApplicationStatus.rejected.name,
        'rejectionReason': reason.trim(),
        'ownerDecisionAtMillis': now.millisecondsSinceEpoch,
      });

      final notifRef = _firestore.collection('notifications').doc();
      final notif = AppNotificationModel(
        id: notifRef.id,
        recipientUid: application.tenantId,
        type: NotificationType.application,
        title: 'Application Update',
        body: 'Your rental application was declined: ${reason.trim()}',
        targetRoute: '/tenant/history',
        entityId: application.id,
        createdAt: now,
      );
      tx.set(notifRef, notif.toMap());
    });
  }

  @override
  Future<void> terminateOrCompleteAgreement({
    required String agreementId,
    required String ownerId,
    required AgreementStatus newStatus,
  }) async {
    if (newStatus != AgreementStatus.completed &&
        newStatus != AgreementStatus.terminated) {
      throw Exception('Agreement can only transition to completed or terminated.');
    }

    await _firestore.runTransaction((tx) async {
      final agrRef = _firestore.collection('agreements').doc(agreementId);
      final agrSnap = await tx.get(agrRef);
      if (!agrSnap.exists || agrSnap.data() == null) {
        throw Exception('Agreement not found.');
      }
      final agr =
          RentalAgreementModel.fromMap(agrSnap.data()!, id: agrSnap.id);
      if (agr.ownerId != ownerId) throw Exception('Unauthorized.');
      if (agr.status != AgreementStatus.active) {
        throw Exception('Only active agreements can be closed.');
      }

      final propRef = _firestore.collection('properties').doc(agr.propertyId);
      tx.update(agrRef, {'status': newStatus.name});
      tx.update(propRef, {
        'status': PropertyStatus.available.name,
        'activeAgreementId': null,
      });
    });
  }
}

final ownerLeaseRepositoryProvider = Provider<OwnerLeaseRepository>((ref) {
  return FirebaseOwnerLeaseRepository();
});
