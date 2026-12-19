import '../models/application_model.dart';
import '../models/owner_workspace_models.dart';
import '../models/tenant_dashboard_models.dart';
import '../models/tenant_history_models.dart';

// NEW UPDATE (Mini Phase 3.3 - Canonical Bidirectional Lease & Application Mappers)
Map<String, dynamic> messageToMap(LeaseNegotiationMessage msg) => {
      'senderRole': msg.senderRole,
      'senderName': msg.senderName,
      'message': msg.message,
      'proposedRent': msg.proposedRent,
      'timestampLabel': msg.timestampLabel,
    };

LeaseNegotiationMessage messageFromMap(Map<String, dynamic> map) =>
    LeaseNegotiationMessage(
      senderRole: map['senderRole'] as String? ?? 'tenant',
      senderName: map['senderName'] as String? ?? 'User',
      message: map['message'] as String? ?? '',
      proposedRent: (map['proposedRent'] as num?)?.toInt(),
      timestampLabel: map['timestampLabel'] as String? ?? 'Earlier',
    );

/// Enforces the One Active Lease Rule across both Owner approval and Tenant counter-offer acceptance.
String? validateOneActiveLeaseRule({
  required bool hasActiveLease,
  required bool vacateNoticeSubmitted,
  String? activeLeaseTitle,
}) {
  if (hasActiveLease && !vacateNoticeSubmitted) {
    final target = (activeLeaseTitle ?? '').trim().isNotEmpty
        ? ' (${activeLeaseTitle!.trim()})'
        : '';
    return 'One Active Lease Rule: Tenant must submit a 2-month Notice to Vacate on their current active lease$target before activating a new lease.';
  }
  return null;
}

String scopedApplicationDocId(String rawId, String tenantId) {
  final safeTenant = tenantId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  if (safeTenant.isEmpty || rawId.endsWith('-$safeTenant')) return rawId;
  return '$rawId-$safeTenant';
}

Map<String, dynamic> applicationToFirestoreMap({
  required RequestedLeaseItem item,
  required String tenantId,
  required String tenantName,
  String tenantEmail = '',
  String tenantPhone = '',
  String tenantNid = '',
  String tenantOccupation = 'Resident',
  double tenantRating = 4.8,
  String unitLabel = '',
  bool hasCurrentActiveLease = false,
  String? currentLeaseEndLabel,
  bool vacateNoticeSubmitted = false,
  int securityDeposit = 0,
  int serviceCharge = 0,
  String paymentMethod = 'bKash / Bank Transfer',
  int noticeDays = 60,
}) {
  final lastProposedRent = item.messages
      .reversed
      .map((m) => m.proposedRent)
      .whereType<int>()
      .firstOrNull;
  final effectiveUnit = unitLabel.trim().isNotEmpty
      ? unitLabel.trim()
      : (item.propertyTitle.contains('•')
          ? item.propertyTitle.split('•').last.trim()
          : '');
  final effectiveTitle = item.propertyTitle.contains('•')
      ? item.propertyTitle.split('•').first.trim()
      : item.propertyTitle;

  return {
    'id': scopedApplicationDocId(item.id, tenantId),
    'propertyId': item.propertyId,
    'propertyTitle': effectiveTitle,
    'fullPropertyTitle': item.propertyTitle,
    'unitLabel': effectiveUnit,
    'address': item.address,
    'ownerId': item.ownerId,
    'ownerName': item.landlordName,
    'tenantId': tenantId,
    'tenantName': tenantName,
    'tenantOccupation': tenantOccupation,
    'tenantPhone': tenantPhone,
    'tenantEmail': tenantEmail,
    'nidNumber': tenantNid,
    'nidReviewed': false,
    'tenantRating': tenantRating,
    'monthlyRent': item.monthlyRent,
    'proposedRent': lastProposedRent,
    'securityDeposit':
        securityDeposit > 0 ? securityDeposit : item.monthlyRent * 2,
    'serviceCharge': serviceCharge,
    'paymentMethod': paymentMethod,
    'noticeDays': noticeDays,
    'negotiationNote': item.note,
    'submittedAtLabel': item.requestedAtLabel,
    'status': item.status.name,
    'requestedMoveInMonth': item.requestedMoveInMonth,
    'counterOfferRent': item.counterOfferRent,
    'counterOfferNote': item.counterOfferNote,
    'hasCurrentActiveLease': hasCurrentActiveLease,
    'currentLeaseEndLabel': currentLeaseEndLabel,
    'vacateNoticeSubmitted': vacateNoticeSubmitted,
    'sharePhoneBeforeApproval': item.sharePhoneBeforeApproval,
    'messages': item.messages.map(messageToMap).toList(),
  };
}

LeaseRequestStatus _parseTenantStatus(String? raw) {
  for (final s in LeaseRequestStatus.values) {
    if (s.name == raw) return s;
  }
  return LeaseRequestStatus.pending;
}

OwnerApplicationStatus _parseOwnerStatus(String? raw) {
  return switch (raw) {
    'approved' => OwnerApplicationStatus.approved,
    'rejected' || 'cancelled' => OwnerApplicationStatus.rejected,
    'negotiating' || 'counterOffer' => OwnerApplicationStatus.negotiating,
    _ => OwnerApplicationStatus.pending,
  };
}

RequestedLeaseItem requestedLeaseFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final fullTitle = (data['fullPropertyTitle'] as String? ?? '').trim();
  final title = fullTitle.isNotEmpty
      ? fullTitle
      : '${data['propertyTitle'] ?? 'Property'}${(data['unitLabel'] as String? ?? '').isNotEmpty ? ' • ${data['unitLabel']}' : ''}';
  final rawMessages = data['messages'] as List<dynamic>? ?? const [];

  return RequestedLeaseItem(
    id: data['id'] as String? ?? docId,
    propertyId: data['propertyId'] as String? ?? '',
    propertyTitle: title,
    address: data['address'] as String? ?? '',
    ownerId: data['ownerId'] as String? ?? '',
    landlordName: data['ownerName'] as String? ?? 'Property Owner',
    monthlyRent: (data['monthlyRent'] as num?)?.toInt() ?? 0,
    requestedAtLabel: data['submittedAtLabel'] as String? ?? 'Just now',
    note: data['negotiationNote'] as String?,
    status: _parseTenantStatus(data['status'] as String?),
    requestedMoveInMonth:
        data['requestedMoveInMonth'] as String? ?? 'Immediate',
    counterOfferRent: (data['counterOfferRent'] as num?)?.toInt(),
    counterOfferNote: data['counterOfferNote'] as String?,
    sharePhoneBeforeApproval:
        data['sharePhoneBeforeApproval'] as bool? ?? false,
    messages: rawMessages
        .whereType<Map<String, dynamic>>()
        .map(messageFromMap)
        .toList(),
  );
}

OwnerApplicationItem ownerApplicationFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final rawMessages = data['messages'] as List<dynamic>? ?? const [];
  return OwnerApplicationItem(
    id: data['id'] as String? ?? docId,
    propertyId: data['propertyId'] as String? ?? '',
    propertyTitle: data['propertyTitle'] as String? ?? 'Property',
    unitLabel: data['unitLabel'] as String? ?? '',
    tenantId: data['tenantId'] as String? ?? '',
    tenantName: data['tenantName'] as String? ?? 'Tenant',
    tenantOccupation: data['tenantOccupation'] as String? ?? 'Resident',
    tenantPhone: data['tenantPhone'] as String? ?? '',
    tenantEmail: data['tenantEmail'] as String? ?? '',
    nidNumber: data['nidNumber'] as String? ?? '',
    nidReviewed: data['nidReviewed'] as bool? ?? false,
    tenantRating: (data['tenantRating'] as num?)?.toDouble() ?? 4.8,
    monthlyRent: (data['monthlyRent'] as num?)?.toInt() ?? 0,
    proposedRent: (data['proposedRent'] as num?)?.toInt(),
    negotiationNote: data['negotiationNote'] as String?,
    submittedAtLabel: data['submittedAtLabel'] as String? ?? 'Just now',
    status: _parseOwnerStatus(data['status'] as String?),
    requestedMoveInMonth:
        data['requestedMoveInMonth'] as String? ?? 'Immediate',
    hasCurrentActiveLease: data['hasCurrentActiveLease'] as bool? ?? false,
    currentLeaseEndLabel: data['currentLeaseEndLabel'] as String?,
    vacateNoticeSubmitted: data['vacateNoticeSubmitted'] as bool? ?? false,
    sharePhoneBeforeApproval:
        data['sharePhoneBeforeApproval'] as bool? ?? false,
    messages: rawMessages
        .whereType<Map<String, dynamic>>()
        .map(messageFromMap)
        .toList(),
  );
}

Map<String, dynamic> agreementToFirestoreMap({
  required String agreementId,
  required String propertyId,
  required String propertyTitle,
  required String address,
  required String ownerId,
  required String ownerName,
  double ownerRating = 4.9,
  required String tenantId,
  required String tenantName,
  String tenantOccupation = 'Resident',
  String tenantPhone = '',
  String tenantEmail = '',
  String tenantNid = '',
  required int monthlyRent,
  required int securityDeposit,
  int serviceCharge = 2000,
  required DateTime startDate,
  required DateTime endDate,
  String paymentMethod = 'bKash / Bank Transfer',
  int noticeDays = 60,
  bool vacateNoticeSubmitted = false,
  String status = 'active',
}) {
  return {
    'id': agreementId,
    'propertyId': propertyId,
    'propertyTitle': propertyTitle,
    'address': address,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'ownerRating': ownerRating,
    'tenantId': tenantId,
    'tenantName': tenantName,
    'tenantOccupation': tenantOccupation,
    'tenantPhone': tenantPhone,
    'tenantEmail': tenantEmail,
    'tenantNid': tenantNid,
    'monthlyRent': monthlyRent,
    'securityDeposit': securityDeposit,
    'serviceCharge': serviceCharge,
    'startDateMillis': startDate.millisecondsSinceEpoch,
    'endDateMillis': endDate.millisecondsSinceEpoch,
    'paymentMethod': paymentMethod,
    'noticeDays': noticeDays,
    'vacateNoticeSubmitted': vacateNoticeSubmitted,
    'status': status,
  };
}

DateTime _dateFromMillis(dynamic raw, DateTime fallback) {
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  if (raw is num) return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
  if (raw is String) return DateTime.tryParse(raw) ?? fallback;
  return fallback;
}

OwnerActiveLease ownerActiveLeaseFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final now = DateTime.now();
  return OwnerActiveLease(
    id: data['id'] as String? ?? docId,
    propertyId: data['propertyId'] as String? ?? '',
    propertyTitle: data['propertyTitle'] as String? ?? 'Active Property',
    address: data['address'] as String? ?? 'Dhaka',
    tenantId: data['tenantId'] as String? ?? '',
    tenantName: data['tenantName'] as String? ?? 'Tenant',
    tenantOccupation: data['tenantOccupation'] as String? ?? 'Resident',
    tenantPhone: data['tenantPhone'] as String? ?? '',
    tenantEmail: data['tenantEmail'] as String? ?? '',
    tenantNid: data['tenantNid'] as String? ?? '',
    monthlyRent: (data['monthlyRent'] as num?)?.toInt() ?? 0,
    securityDeposit: (data['securityDeposit'] as num?)?.toInt() ?? 0,
    serviceCharge: (data['serviceCharge'] as num?)?.toInt() ?? 0,
    startDate: _dateFromMillis(data['startDateMillis'], now),
    endDate: _dateFromMillis(
      data['endDateMillis'],
      DateTime(now.year + 1, now.month, now.day),
    ),
    paymentMethod:
        data['paymentMethod'] as String? ?? 'bKash / Bank Transfer',
    noticeDays: (data['noticeDays'] as num?)?.toInt() ?? 60,
  );
}

ActiveLeaseInfo tenantActiveLeaseFromFirestoreMap(Map<String, dynamic> data) {
  final now = DateTime.now();
  return ActiveLeaseInfo(
    title: data['propertyTitle'] as String? ?? 'Active Lease',
    address: data['address'] as String? ?? 'Dhaka',
    landlordName: data['ownerName'] as String? ?? 'Property Owner',
    landlordRating: (data['ownerRating'] as num?)?.toDouble() ?? 4.9,
    photoUrl: '',
    monthlyRent: (data['monthlyRent'] as num?)?.toInt() ?? 0,
    escrowDeposit: (data['securityDeposit'] as num?)?.toInt() ?? 0,
    leaseStart: _dateFromMillis(data['startDateMillis'], now),
    leaseEnd: _dateFromMillis(
      data['endDateMillis'],
      DateTime(now.year + 1, now.month, now.day),
    ),
  );
}

PastTenancy pastTenancyFromFirestoreMap(Map<String, dynamic> data) {
  final now = DateTime.now();
  final start = _dateFromMillis(data['startDateMillis'], now);
  final end = _dateFromMillis(data['endDateMillis'], now);
  final months =
      ((end.year - start.year) * 12 + end.month - start.month).clamp(1, 120);
  return PastTenancy(
    title: data['propertyTitle'] as String? ?? 'Past Property',
    address: data['address'] as String? ?? 'Dhaka',
    periodLabel: '${start.year} – ${end.year}',
    durationLabel: '$months mos completed',
    depositReturned: data['depositReturned'] as bool? ?? true,
  );
}

TenantDashboardData tenantDashboardFromAgreementMap({
  required String tenantFullName,
  Map<String, dynamic>? activeAgreement,
}) {
  if (activeAgreement == null) {
    return TenantDashboardData(
      tenantFullName: tenantFullName,
      propertyName: '',
      unitName: '',
      area: '',
      monthlyRent: 0,
      serviceCharge: 0,
      rentDueDate: DateTime.now(),
      rentPaid: true,
      activeLease: null,
      ledger: const [],
    );
  }

  final now = DateTime.now();
  final rawTitle = activeAgreement['propertyTitle'] as String? ?? 'Active Lease';
  final parts = rawTitle.split('•');
  final propertyName = parts.first.trim();
  final unitName = parts.length > 1 ? parts.sublist(1).join('•').trim() : '';
  final address = activeAgreement['address'] as String? ?? 'Dhaka';
  final start = _dateFromMillis(activeAgreement['startDateMillis'], now);
  final end = _dateFromMillis(
    activeAgreement['endDateMillis'],
    DateTime(now.year + 1, now.month, now.day),
  );
  final totalMonths =
      ((end.year - start.year) * 12 + end.month - start.month).clamp(1, 120);

  return TenantDashboardData(
    tenantFullName: tenantFullName,
    propertyName: propertyName,
    unitName: unitName,
    area: address.split(',').last.trim(),
    monthlyRent: (activeAgreement['monthlyRent'] as num?)?.toDouble() ?? 0,
    serviceCharge: (activeAgreement['serviceCharge'] as num?)?.toDouble() ?? 0,
    rentDueDate: DateTime(now.year, now.month, 5),
    rentPaid: false,
    activeLease: LeaseDetails(
      propertyPhotoUrl: '',
      title: rawTitle,
      specs: '$totalMonths Months • ${activeAgreement['paymentMethod'] ?? 'bKash'}',
      address: address,
      leaseLengthLabel: '$totalMonths Months',
      landlordName: activeAgreement['ownerName'] as String? ?? 'Property Owner',
      landlordPhotoUrl: '',
      landlordRating:
          (activeAgreement['ownerRating'] as num?)?.toDouble() ?? 4.9,
      leaseStart: start,
      leaseEnd: end,
      securityDeposit:
          (activeAgreement['securityDeposit'] as num?)?.toDouble() ?? 0,
    ),
    ledger: [
      LedgerEntry(
        type: LedgerEntryType.notice,
        title: 'Active Lease Synced',
        detail:
            'Monthly rent ledger active with ${activeAgreement['ownerName'] ?? 'Owner'}.',
        date: start,
      ),
    ],
  );
}
