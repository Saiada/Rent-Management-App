import 'package:intl/intl.dart';

import '../constants/formatters.dart';
import '../models/browse_properties_models.dart';
import '../models/lease_review_models.dart';
import '../models/owner_workspace_models.dart';
import '../models/property_detail_models.dart';

// NEW UPDATE (Mini Phase 3.2 - Canonical Bidirectional Property & Lease Template Mappers)
String formatLeaseEndLabel(DateTime end) =>
    DateFormat('dd MMM yyyy').format(end);

String _resolveOccupiedContractInfo(
  Map<String, dynamic> data,
  OwnerLeaseTemplate tpl,
) {
  final rawLabel = (data['activeLeaseEndLabel'] as String? ?? '').trim();
  if (rawLabel.isNotEmpty) {
    return 'On an Active Lease • Ends $rawLabel';
  }
  final endMillis = (data['activeLeaseEndMillis'] as num?)?.toInt();
  if (endMillis != null && endMillis > 0) {
    final formatted =
        formatLeaseEndLabel(DateTime.fromMillisecondsSinceEpoch(endMillis));
    return 'On an Active Lease • Ends $formatted';
  }
  final minDur = (data['minLeaseDuration'] as String? ?? '').trim();
  final durText = minDur.isNotEmpty
      ? minDur
      : '${tpl.leaseDurationMonths} ${tpl.leaseDurationMonths == 1 ? 'Month' : 'Months'}';
  return 'On Contract • $durText';
}

int _parseFirstInt(String raw, int fallback) {
  final match = RegExp(r'\d+').firstMatch(raw);
  if (match == null) return fallback;
  return int.tryParse(match.group(0) ?? '') ?? fallback;
}

Map<String, dynamic> propertyToFirestoreMap({
  required OwnerPropertyItem property,
  required String ownerId,
  required String ownerName,
  String ownerEmail = '',
  String ownerPhone = '',
  double ownerRating = 0.0,
  int ownerRatingCount = 0,
  OwnerLeaseTemplate? template,
}) {
  final durationMonths = template?.leaseDurationMonths ??
      _parseFirstInt(property.minLeaseDuration, 12);
  final noticeDays = template?.noticeDays ??
      (_parseFirstInt(property.noticePeriod, 2) * 30).clamp(30, 365);

  final effectiveTemplate = template ??
      OwnerLeaseTemplate(
        id: 'tpl-${property.id}',
        propertyId: property.id,
        propertyTitle: '${property.title} ${property.unitLabel}'.trim(),
        propertyAddress: property.address,
        monthlyRent: property.monthlyRent,
        securityDeposit: property.securityDeposit,
        serviceCharge: property.serviceCharge,
        leaseDurationMonths: durationMonths,
        noticeDays: noticeDays,
        paymentMethod: 'bKash / Bank Transfer',
        tenantPaysUtilities: true,
        renewalByMutualAgreement: true,
        paymentWindow: '1st to 5th',
        tenantPreference: property.tenantPreference,
        houseRules: property.houseRules,
      );

  return {
    'id': property.id,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'ownerEmail': ownerEmail,
    'ownerPhone': ownerPhone,
    'ownerRating': ownerRating,
    'ownerRatingCount': ownerRatingCount,
    'title': property.title,
    'unitLabel': property.unitLabel,
    'address': property.address,
    'area': property.area,
    'bedrooms': property.bedrooms,
    'bathrooms': property.bathrooms,
    'balconies': property.balconies,
    'sqft': property.sqft,
    'monthlyRent': effectiveTemplate.monthlyRent,
    'securityDeposit': effectiveTemplate.securityDeposit,
    'serviceCharge': effectiveTemplate.serviceCharge,
    'amenities': property.amenities,
    'minLeaseDuration':
        '${effectiveTemplate.leaseDurationMonths} ${effectiveTemplate.leaseDurationMonths == 1 ? 'Month' : 'Months'}',
    'noticePeriod': effectiveTemplate.noticeDays < 30
        ? '${effectiveTemplate.noticeDays} Days'
        : '${(effectiveTemplate.noticeDays / 30).round().clamp(1, 12)} ${(effectiveTemplate.noticeDays / 30).round().clamp(1, 12) == 1 ? 'Month' : 'Months'}',
    'tenantPreference': effectiveTemplate.tenantPreference,
    'houseRules': effectiveTemplate.houseRules,
    'occupied': property.occupied,
    'status': property.occupied ? 'occupied' : 'vacant',
    'tenantName': property.tenantName,
    'tenantRating': property.tenantRating,
    'statusNote': property.statusNote,
    'leaseLinkToken': property.leaseLinkToken,
    'leaseTemplate': effectiveTemplate.toJson(),
  };
}

OwnerPropertyItem propertyFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final tpl = data['leaseTemplate'] as Map<String, dynamic>?;
  final monthlyRent = (tpl?['monthlyRent'] as num?)?.toInt() ??
      (data['monthlyRent'] as num?)?.toInt() ??
      0;
  final securityDeposit = (tpl?['securityDeposit'] as num?)?.toInt() ??
      (data['securityDeposit'] as num?)?.toInt() ??
      0;
  final serviceCharge = (tpl?['serviceCharge'] as num?)?.toInt() ??
      (data['serviceCharge'] as num?)?.toInt() ??
      0;

  return OwnerPropertyItem(
    id: data['id'] as String? ?? docId,
    title: data['title'] as String? ?? 'Property',
    unitLabel: data['unitLabel'] as String? ?? '',
    address: data['address'] as String? ?? '',
    area: data['area'] as String? ?? '',
    bedrooms: (data['bedrooms'] as num?)?.toInt() ?? 2,
    bathrooms: (data['bathrooms'] as num?)?.toInt() ?? 2,
    balconies: (data['balconies'] as num?)?.toInt() ?? 1,
    sqft: (data['sqft'] as num?)?.toInt() ?? 1200,
    monthlyRent: monthlyRent,
    securityDeposit: securityDeposit,
    serviceCharge: serviceCharge,
    amenities: (data['amenities'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [],
    minLeaseDuration: data['minLeaseDuration'] as String? ?? '12 Months',
    noticePeriod: data['noticePeriod'] as String? ?? '2 Months',
    tenantPreference: data['tenantPreference'] as String? ?? 'Any',
    houseRules: data['houseRules'] as String? ?? '',
    occupied: data['occupied'] as bool? ?? false,
    tenantName: data['tenantName'] as String?,
    tenantRating: (data['tenantRating'] as num?)?.toDouble(),
    statusNote: data['statusNote'] as String? ?? 'Ready to Share',
    leaseLinkToken: data['leaseLinkToken'] as String? ?? docId,
  );
}

OwnerLeaseTemplate templateFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final rawTpl = data['leaseTemplate'] as Map<String, dynamic>?;
  if (rawTpl != null) {
    final parsed = OwnerLeaseTemplate.fromJson(rawTpl);
    return OwnerLeaseTemplate(
      id: parsed.id.isEmpty ? 'tpl-$docId' : parsed.id,
      propertyId: parsed.propertyId.isEmpty ? docId : parsed.propertyId,
      propertyTitle: parsed.propertyTitle.isEmpty
          ? '${data['title'] ?? 'Property'} ${data['unitLabel'] ?? ''}'.trim()
          : parsed.propertyTitle,
      propertyAddress: parsed.propertyAddress.isEmpty
          ? (data['address'] as String? ?? '')
          : parsed.propertyAddress,
      monthlyRent: parsed.monthlyRent,
      securityDeposit: parsed.securityDeposit,
      serviceCharge: parsed.serviceCharge,
      leaseDurationMonths: parsed.leaseDurationMonths,
      noticeDays: parsed.noticeDays,
      paymentMethod: parsed.paymentMethod,
      tenantPaysUtilities: parsed.tenantPaysUtilities,
      renewalByMutualAgreement: parsed.renewalByMutualAgreement,
      paymentWindow: parsed.paymentWindow,
      tenantPreference: parsed.tenantPreference.isNotEmpty
          ? parsed.tenantPreference
          : (data['tenantPreference'] as String? ?? 'Any'),
      houseRules: parsed.houseRules.isNotEmpty
          ? parsed.houseRules
          : (data['houseRules'] as String? ?? ''),
    );
  }
  final durationMonths =
      _parseFirstInt(data['minLeaseDuration'] as String? ?? '12', 12);
  final rawNotice = (data['noticePeriod'] as String? ?? '2 months').toLowerCase();
  final noticeDays = rawNotice.contains('day')
      ? _parseFirstInt(rawNotice, 15)
      : _parseFirstInt(rawNotice, 2) * 30;
  return OwnerLeaseTemplate(
    id: 'tpl-$docId',
    propertyId: docId,
    propertyTitle:
        '${data['title'] as String? ?? 'Property'} ${data['unitLabel'] as String? ?? ''}'
            .trim(),
    propertyAddress: data['address'] as String? ?? '',
    monthlyRent: (data['monthlyRent'] as num?)?.toInt() ?? 0,
    securityDeposit: (data['securityDeposit'] as num?)?.toInt() ?? 0,
    serviceCharge: (data['serviceCharge'] as num?)?.toInt() ?? 0,
    leaseDurationMonths: durationMonths,
    noticeDays: noticeDays,
    paymentMethod: 'bKash / Bank Transfer',
    tenantPaysUtilities: true,
    renewalByMutualAgreement: true,
    paymentWindow: '1st to 5th',
    tenantPreference: data['tenantPreference'] as String? ?? 'Any',
    houseRules: data['houseRules'] as String? ?? '',
  );
}

PropertyListing listingFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final tpl = templateFromFirestoreMap(docId, data);
  final amenities = (data['amenities'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ??
      const <String>[];
  final isOccupied =
      data['occupied'] == true || data['status'] == 'occupied';
  final contractInfo =
      isOccupied ? _resolveOccupiedContractInfo(data, tpl) : '';
  final serviceLabel = tpl.serviceCharge > 0
      ? 'Service charge ${formatBdt(tpl.serviceCharge)} extra'
      : 'Utility sub-meters separate';
  return PropertyListing(
    id: docId,
    title: data['title'] as String? ?? 'Property',
    unitLabel: data['unitLabel'] as String? ?? '',
    address: data['address'] as String? ?? '',
    area: data['area'] as String? ?? 'Dhaka',
    photoUrl: '',
    beds: (data['bedrooms'] as num?)?.toInt() ?? 2,
    baths: (data['bathrooms'] as num?)?.toInt() ?? 2,
    sqft: (data['sqft'] as num?)?.toInt() ?? 1200,
    extraSpec: amenities.isNotEmpty
        ? amenities.first
        : '${(data['balconies'] as num?)?.toInt() ?? 1} Balcony',
    status: PropertyStatus.readyForLease,
    landlordName: data['ownerName'] as String? ?? 'Verified Owner',
    landlordRating: (data['ownerRating'] as num?)?.toDouble() ?? 4.8,
    monthlyRent: tpl.monthlyRent.toDouble(),
    serviceCharge: tpl.serviceCharge.toDouble(),
    rentNote: serviceLabel,
    isOccupied: isOccupied,
    contractInfo: contractInfo,
  );
}

AmenityIcon _iconForAmenity(String label) {
  final lower = label.toLowerCase();
  if (lower.contains('generator') || lower.contains('power')) {
    return AmenityIcon.generator;
  }
  if (lower.contains('parking')) return AmenityIcon.parking;
  if (lower.contains('guard') || lower.contains('cctv')) {
    return AmenityIcon.guard;
  }
  if (lower.contains('lift') || lower.contains('elevator')) {
    return AmenityIcon.lift;
  }
  if (lower.contains('intercom')) return AmenityIcon.intercom;
  return AmenityIcon.balcony;
}

PropertyDetail detailFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final prop = propertyFromFirestoreMap(docId, data);
  final tpl = templateFromFirestoreMap(docId, data);
  final ownerId = data['ownerId'] as String? ?? 'owner-rafiq';
  final ownerName = data['ownerName'] as String? ?? 'Verified Owner';
  final ownerRating = (data['ownerRating'] as num?)?.toDouble() ?? 4.8;
  final ownerRatingCount = (data['ownerRatingCount'] as num?)?.toInt() ?? 0;

  return PropertyDetail(
    id: docId,
    ownerId: ownerId,
    categoryLabel: 'Residential • ${prop.unitLabel}',
    moveInReady: !prop.occupied,
    title: '${prop.title} • ${prop.unitLabel}',
    address: prop.address,
    photoCount: 1,
    monthlyRent: tpl.monthlyRent.toDouble(),
    advanceDeposit: tpl.securityDeposit.toDouble(),
    depositNote: '(Refundable Security Deposit)',
    specs: [
      PropertySpec(
        icon: SpecIcon.bed,
        label: 'Bedrooms',
        value: '${prop.bedrooms} Bed',
      ),
      PropertySpec(
        icon: SpecIcon.bath,
        label: 'Bathrooms',
        value: '${prop.bathrooms} Bath',
      ),
      PropertySpec(
        icon: SpecIcon.space,
        label: 'Floor Space',
        value: '${prop.sqft} SQFT',
      ),
      PropertySpec(
        icon: SpecIcon.elevation,
        label: 'Tenancy',
        value: '${tpl.leaseDurationMonths} Months',
      ),
    ],
    landlord: LandlordSummary(
      name: ownerName,
      avatarUrl: '',
      rating: ownerRating,
      endorsements: ownerRatingCount,
      promptLabel: 'VERIFIED OWNER',
      promptDetail: 'Smart NID verified host on Rentley',
      escrowLabel: 'TRANSPARENT LEDGER',
      escrowDetail: 'Clear advance & monthly payment receipts',
    ),
    ledger: [
      LedgerBreakdownRow(
        label: 'Base Monthly Rent',
        trailing: formatBdt(tpl.monthlyRent),
      ),
      LedgerBreakdownRow(
        label: 'Monthly Building Service Charge',
        subtext: 'Society maintenance, lift, generator & security',
        trailing: formatBdt(tpl.serviceCharge),
      ),
      LedgerBreakdownRow(
        label: 'Refundable Security Deposit',
        subtext: 'Recorded in your signed rental agreement',
        trailing: formatBdt(tpl.securityDeposit),
      ),
      LedgerBreakdownRow(
        label: 'Utilities & Payment Method',
        subtext: tpl.tenantPaysUtilities
            ? 'Paid per actual meter • ${tpl.paymentMethod}'
            : 'Included in service • ${tpl.paymentMethod}',
        trailing: tpl.tenantPaysUtilities ? 'At Actual Meter' : 'Included',
        highlightTrailing: true,
      ),
    ],
    amenities: prop.amenities
        .map((label) => PropertyAmenity(icon: _iconForAmenity(label), title: label))
        .toList(),
    isOccupied: prop.occupied,
    contractInfo: prop.occupied ? _resolveOccupiedContractInfo(data, tpl) : '',
  );
}

LeaseReviewData leaseReviewFromFirestoreMap(
  String docId,
  Map<String, dynamic> data,
) {
  final prop = propertyFromFirestoreMap(docId, data);
  final tpl = templateFromFirestoreMap(docId, data);
  final ownerId = data['ownerId'] as String? ?? 'owner-rafiq';
  final ownerName = data['ownerName'] as String? ?? 'Verified Owner';
  final noticeLabel = tpl.noticeDays < 30
      ? '${tpl.noticeDays} days'
      : '${(tpl.noticeDays / 30).round().clamp(1, 12)} month(s) (${tpl.noticeDays} days)';
  final effectivePreference = tpl.tenantPreference.isNotEmpty
      ? tpl.tenantPreference
      : prop.tenantPreference;
  final effectiveRules =
      tpl.houseRules.trim().isNotEmpty ? tpl.houseRules.trim() : prop.houseRules.trim();

  final clauses = <LeaseClause>[
    LeaseClause(
      number: 1,
      title: 'Premises & Permitted Use',
      body:
          'The Tenant shall occupy ${prop.title} (${prop.unitLabel}) solely for residential use ($effectivePreference preference). Subletting is prohibited without prior written approval.',
    ),
    LeaseClause(
      number: 2,
      title: 'Monthly Rent & Service Charge',
      body:
          'Monthly rent is ${formatBdt(tpl.monthlyRent)} plus a monthly service charge of ${formatBdt(tpl.serviceCharge)}, payable via ${tpl.paymentMethod} during the ${tpl.paymentWindow} of each month.',
    ),
    LeaseClause(
      number: 3,
      title: 'Security Deposit Protocol',
      body:
          'A refundable security deposit of ${formatBdt(tpl.securityDeposit)} is recorded in the Rentley ledger and reconciled upon vacant possession handover.',
    ),
    LeaseClause(
      number: 4,
      title: 'Utilities & Bills',
      body: tpl.tenantPaysUtilities
          ? 'Electricity, gas, and water bills are borne by the Tenant based on actual sub-meter/card usage.'
          : 'Standard utility connections are coordinated by the Owner per building rules.',
    ),
    LeaseClause(
      number: 5,
      title: 'Notice Period & Renewal',
      body:
          'Termination requires $noticeLabel prior written notice on Rentley. ${tpl.renewalByMutualAgreement ? 'Lease renewal is available by mutual agreement.' : 'Extension requires a fresh agreement.'}',
    ),
    if (effectiveRules.isNotEmpty)
      LeaseClause(
        number: 6,
        title: 'Owner House Rules',
        body: effectiveRules,
      ),
  ];

  return LeaseReviewData(
    id: docId,
    status: LeaseReviewStatus.awaitingTenantSignature,
    ownerId: ownerId,
    landlordName: ownerName,
    propertyTitle: '${prop.title} • ${prop.unitLabel}',
    zoneLabel: prop.address,
    agreedMonthlyRent: tpl.monthlyRent.toDouble(),
    securityDeposit: tpl.securityDeposit.toDouble(),
    depositNote: 'Refundable Security Deposit',
    tenancyDuration:
        '${tpl.leaseDurationMonths} ${tpl.leaseDurationMonths == 1 ? 'Month' : 'Months'}',
    tenancyPeriod: 'Starts on agreed move-in date',
    rentPaymentWindow: tpl.paymentWindow,
    rentPaymentNote: tpl.paymentMethod,
    deedTitle: 'RESIDENTIAL TENANCY AGREEMENT DEED',
    deedSubtitle:
        'Under Dhaka Metropolitan Police (DMP) Citizen Verification Registry & Bangladesh Rent Control Act 1991',
    clauses: clauses,
    signatures: [
      LeaseSignature(
        role: 'Owner',
        name: ownerName,
        methodLabel: 'Smart NID Verified',
        nidNumber: 'Verified Host',
        status: SignatureStatus.signed,
        dateLabel: 'READY',
      ),
      const LeaseSignature(
        role: 'Tenant',
        name: 'You (Applicant)',
        methodLabel: 'Verified NID',
        nidNumber: 'Attach on Apply',
        status: SignatureStatus.awaiting,
      ),
    ],
  );
}

/// Filters live property documents to vacant listings NOT owned by [currentUid]
/// (No Self-Rental enforcement on Tenant Browse).
List<Map<String, dynamic>> filterVacantExcludingOwner(
  List<Map<String, dynamic>> docs,
  String currentUid,
) {
  final uid = currentUid.trim();
  return docs.where((d) {
    final occupied = d['occupied'] == true || d['status'] == 'occupied';
    if (occupied) return false;
    final ownerId = (d['ownerId'] as String? ?? '').trim();
    if (uid.isNotEmpty && ownerId == uid) return false;
    return true;
  }).toList();
}
