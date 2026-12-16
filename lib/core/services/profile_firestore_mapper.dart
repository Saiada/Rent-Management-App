import 'package:intl/intl.dart';

import '../constants/formatters.dart';
import '../models/owner_models.dart' as tenant_owner;
import '../models/owner_workspace_models.dart' as owner_ws;
import '../models/tenant_profile_models.dart';

// NEW UPDATE (Mini Phase 4.2 - Live Profile & NID Lookup Mappers)
int computeTenantTrustScore(List<double> ratings) {
  if (ratings.isEmpty) return 50;
  final avg = ratings.fold<double>(0, (s, r) => s + r) / ratings.length;
  return ((avg / 5) * 100).round().clamp(0, 100);
}

String _areaFromAddress(String? rawAddress, {String fallback = 'Bangladesh'}) {
  final clean = (rawAddress ?? '').trim();
  if (clean.isEmpty) return fallback;
  final parts =
      clean.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  return parts.isNotEmpty ? parts.last : fallback;
}

tenant_owner.OwnerProfileData ownerProfileFromFirestore({
  required String ownerId,
  required Map<String, dynamic> userData,
  required List<Map<String, dynamic>> propertyDocs,
  required List<Map<String, dynamic>> tenantRatings,
}) {
  final nid = userData['nid'] as Map<String, dynamic>?;
  final nidNumber = nid?['nidNumber'] as String? ?? '';
  final area = _areaFromAddress(nid?['address'] as String?, fallback: 'Dhaka');

  final parsedRatings = tenantRatings
      .map((r) => (r['score'] as num?)?.toDouble() ?? 5.0)
      .toList();
  final computedAvg = parsedRatings.isEmpty
      ? 0.0
      : double.parse(
          (parsedRatings.fold<double>(0, (s, r) => s + r) /
                  parsedRatings.length)
              .toStringAsFixed(2),
        );
  final storedAvg = (userData['avgRating'] as num?)?.toDouble() ?? 0.0;
  final rating = parsedRatings.isNotEmpty ? computedAvg : storedAvg;
  final reviewCount = parsedRatings.isNotEmpty
      ? parsedRatings.length
      : ((userData['ratingCount'] as num?)?.toInt() ?? 0);

  final properties = propertyDocs.map((p) {
    final title = p['title'] as String? ?? 'Property';
    final unit = p['unitLabel'] as String? ?? '';
    final fullTitle = unit.isNotEmpty ? '$title • $unit' : title;
    final rent = (p['monthlyRent'] as num?)?.toInt() ?? 0;
    return tenant_owner.OwnerPropertyItem(
      id: p['id'] as String? ?? '',
      title: fullTitle,
      address: p['address'] as String? ?? '',
      rentLabel: '${formatBdt(rent)} / month',
    );
  }).toList();

  final reviews = tenantRatings.map((r) {
    final author = (r['fromName'] as String? ?? '').trim();
    final facility = (r['facilityScore'] as num?)?.toInt();
    return tenant_owner.OwnerReviewItem(
      authorName: author.isNotEmpty ? author : 'Rentley Tenant',
      contextLabel: facility != null
          ? 'Tenant Review • Facility $facility/5'
          : 'Verified Tenant Review',
      rating: (r['score'] as num?)?.toDouble() ?? 5.0,
      text: r['comment'] as String? ?? '',
      verifiedLabel: 'Verified tenancy record',
    );
  }).toList();

  return tenant_owner.OwnerProfileData(
    id: ownerId,
    name: (userData['fullName'] as String? ?? '').trim().isNotEmpty
        ? userData['fullName'] as String
        : 'Property Owner',
    nidNumber: nidNumber,
    area: area,
    rating: rating,
    reviewCount: reviewCount,
    memberSinceLabel: '2026',
    responseRateLabel: 'Verified',
    properties: properties,
    reviews: reviews,
  );
}

TenantProfileData tenantProfileFromFirestore({
  required Map<String, dynamic> userData,
  Map<String, dynamic>? activeAgreement,
  required List<Map<String, dynamic>> paymentDocs,
  required List<Map<String, dynamic>> ownerRatings,
}) {
  final nid = userData['nid'] as Map<String, dynamic>?;
  final location = _areaFromAddress(nid?['address'] as String?);

  final totalCycles = paymentDocs.length;
  final onTimeCount =
      paymentDocs.where((p) => p['status'] == 'confirmed').length;

  final ratingScores = ownerRatings
      .map((r) => (r['score'] as num?)?.toDouble() ?? 5.0)
      .toList();
  final avgScore = ratingScores.isEmpty
      ? 0.0
      : double.parse(
          (ratingScores.fold<double>(0, (s, r) => s + r) /
                  ratingScores.length)
              .toStringAsFixed(2),
        );
  final unitCareLabel = ratingScores.isEmpty
      ? 'New'
      : (avgScore >= 4.5 ? 'Pristine' : 'Good');

  final startMillis = activeAgreement?['startDateMillis'] as num?;
  final sinceLabel = startMillis == null
      ? ''
      : 'Since ${DateFormat('MMM yyyy').format(DateTime.fromMillisecondsSinceEpoch(startMillis.toInt()))}';

  final reviews = ownerRatings.map((r) {
    final author = (r['fromName'] as String? ?? '').trim();
    return OwnerReview(
      authorName: author.isNotEmpty ? author : 'Property Owner',
      authorContextLabel: 'Verified Owner Review',
      rating: (r['score'] as num?)?.toDouble() ?? 5.0,
      text: r['comment'] as String? ?? '',
      verifiedLabel: 'Verified tenancy record',
    );
  }).toList();

  return TenantProfileData(
    occupation: 'Rentley Tenant',
    location: location,
    onTimePayCount: onTimeCount,
    totalCycles: totalCycles,
    unitCareRating: avgScore,
    unitCareLabel: unitCareLabel,
    depositBackLabel: totalCycles > 0 ? 'On Track' : '—',
    activeAgreementTitle: activeAgreement?['propertyTitle'] as String? ?? '',
    activeAgreementAddress: activeAgreement?['address'] as String? ?? '',
    activeAgreementSinceLabel: sinceLabel,
    reviews: reviews,
  );
}

owner_ws.TenantSearchResult tenantSearchResultFromFirestore({
  required String tenantUid,
  required Map<String, dynamic> userData,
  required List<Map<String, dynamic>> completedAgreements,
  required List<Map<String, dynamic>> ownerRatings,
}) {
  final nid = userData['nid'] as Map<String, dynamic>?;
  final nidNumber = nid?['nidNumber'] as String? ?? '';
  final area = _areaFromAddress(nid?['address'] as String?, fallback: 'Dhaka');

  final scores = ownerRatings
      .map((r) => (r['score'] as num?)?.toDouble() ?? 5.0)
      .toList();
  final trustScore = computeTenantTrustScore(scores);
  final avgRating = scores.isEmpty
      ? ((userData['avgRating'] as num?)?.toDouble() ?? 0.0)
      : double.parse(
          (scores.fold<double>(0, (s, r) => s + r) / scores.length)
              .toStringAsFixed(2),
        );

  final pastRecords = completedAgreements.map((a) {
    final startMs = (a['startDateMillis'] as num?)?.toInt();
    final endMs = (a['endDateMillis'] as num?)?.toInt();
    final startYear = startMs != null
        ? DateTime.fromMillisecondsSinceEpoch(startMs).year
        : 2025;
    final endYear = endMs != null
        ? DateTime.fromMillisecondsSinceEpoch(endMs).year
        : 2026;
    return owner_ws.TenantPastLeaseRecord(
      propertyTitle: a['propertyTitle'] as String? ?? 'Completed Lease',
      location: a['address'] as String? ?? 'Dhaka',
      ownerName: a['ownerName'] as String? ?? 'Verified Owner',
      periodLabel: '$startYear – $endYear',
      depositReturned: a['depositReturned'] as bool? ?? true,
    );
  }).toList();

  final reviewRecords = ownerRatings.map((r) {
    return owner_ws.TenantReviewRecord(
      ownerName: (r['fromName'] as String? ?? '').trim().isNotEmpty
          ? r['fromName'] as String
          : 'Property Owner',
      propertyContext: 'Agreement #${r['agreementId'] ?? ''}',
      rating: (r['score'] as num?)?.toDouble() ?? 5.0,
      comment: r['comment'] as String? ?? '',
      verifiedLabel: 'Verified owner review',
    );
  }).toList();

  final summary = completedAgreements.isEmpty && ownerRatings.isEmpty
      ? 'NID verified Rentley member. No completed tenancy history yet.'
      : '${completedAgreements.length} completed lease(s) • ${ownerRatings.length} owner endorsement(s) on Rentley.';

  return owner_ws.TenantSearchResult(
    id: tenantUid,
    fullName: (userData['fullName'] as String? ?? '').trim().isNotEmpty
        ? userData['fullName'] as String
        : 'Rentley Tenant',
    nidNumber: nidNumber,
    occupation: 'Rentley Resident',
    area: area,
    trustScore: trustScore,
    avgRating: avgRating,
    completedLeases: completedAgreements.length,
    endorsementSummary: summary,
    completedLeaseRecords: pastRecords,
    ownerReviews: reviewRecords,
  );
}
