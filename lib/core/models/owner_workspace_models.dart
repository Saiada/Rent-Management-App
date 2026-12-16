// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import 'application_model.dart';

enum OwnerApplicationStatus {
  pending,
  negotiating,
  ownerApproved,
  approved,
  completed,
  rejected,
}

enum OwnerPaymentStatus { pending, confirmed, rejected }

class OwnerPropertyItem {
  final String id;
  final String title;
  final String unitLabel;
  final String address;
  final String area;
  final int bedrooms;
  final int bathrooms;
  final int balconies;
  final int sqft;
  final int monthlyRent;
  final int securityDeposit;
  final int serviceCharge;
  final List<String> amenities;
  final String minLeaseDuration;
  final String noticePeriod;
  final String tenantPreference;
  final String houseRules;
  final bool occupied;
  final String? tenantName;
  final double? tenantRating;
  final String statusNote;
  final String leaseLinkToken;

  const OwnerPropertyItem({
    required this.id,
    required this.title,
    required this.unitLabel,
    required this.address,
    required this.area,
    required this.bedrooms,
    required this.bathrooms,
    this.balconies = 1,
    required this.sqft,
    required this.monthlyRent,
    required this.securityDeposit,
    this.serviceCharge = 0,
    this.amenities = const [],
    this.minLeaseDuration = '12 months',
    this.noticePeriod = '2 months',
    this.tenantPreference = 'Any',
    this.houseRules = '',
    required this.occupied,
    this.tenantName,
    this.tenantRating,
    this.statusNote = 'Listed',
    required this.leaseLinkToken,
  });

  String get leaseDeepLink => 'rentley://lease/$leaseLinkToken';

  // UPDATED SECTION (Feedback #7 - Template-to-Property Sync)
  OwnerPropertyItem copyWith({
    bool? occupied,
    String? tenantName,
    double? tenantRating,
    String? statusNote,
    int? monthlyRent,
    int? securityDeposit,
    int? serviceCharge,
    String? minLeaseDuration,
    String? noticePeriod,
  }) =>
      OwnerPropertyItem(
        id: id,
        title: title,
        unitLabel: unitLabel,
        address: address,
        area: area,
        bedrooms: bedrooms,
        bathrooms: bathrooms,
        balconies: balconies,
        sqft: sqft,
        monthlyRent: monthlyRent ?? this.monthlyRent,
        securityDeposit: securityDeposit ?? this.securityDeposit,
        serviceCharge: serviceCharge ?? this.serviceCharge,
        amenities: amenities,
        minLeaseDuration: minLeaseDuration ?? this.minLeaseDuration,
        noticePeriod: noticePeriod ?? this.noticePeriod,
        tenantPreference: tenantPreference,
        houseRules: houseRules,
        occupied: occupied ?? this.occupied,
        tenantName: tenantName ?? this.tenantName,
        tenantRating: tenantRating ?? this.tenantRating,
        statusNote: statusNote ?? this.statusNote,
        leaseLinkToken: leaseLinkToken,
      );
}

class OwnerApplicationItem {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String unitLabel;
  final String tenantId;
  final String tenantName;
  final String tenantOccupation;
  final String tenantPhone;
  final String tenantEmail;
  final String nidNumber;
  final bool nidReviewed;
  final double tenantRating;
  final int monthlyRent;
  final int? proposedRent;
  final String? negotiationNote;
  final String submittedAtLabel;
  final OwnerApplicationStatus status;
  // NEW UPDATE (Mini Phase 2.1 Advance Move-In & Single Active Lease Rule)
  final String requestedMoveInMonth;
  final bool hasCurrentActiveLease;
  final String? currentLeaseEndLabel;
  final bool vacateNoticeSubmitted;
  // NEW UPDATE (Mini Phase 4.1 - Phone Privacy & Communication Thread)
  final bool sharePhoneBeforeApproval;
  final String ownerPhone;
  final List<LeaseNegotiationMessage> messages;
  final int createdAtMillis;

  const OwnerApplicationItem({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.unitLabel,
    required this.tenantId,
    required this.tenantName,
    required this.tenantOccupation,
    this.tenantPhone = '+8801700000000',
    this.tenantEmail = 'applicant@rentley.app',
    required this.nidNumber,
    this.nidReviewed = false,
    required this.tenantRating,
    required this.monthlyRent,
    this.proposedRent,
    this.negotiationNote,
    required this.submittedAtLabel,
    required this.status,
    this.requestedMoveInMonth = 'Immediate',
    this.hasCurrentActiveLease = false,
    this.currentLeaseEndLabel,
    this.vacateNoticeSubmitted = false,
    this.sharePhoneBeforeApproval = false,
    this.ownerPhone = '',
    this.messages = const [],
    this.createdAtMillis = 0,
  });

  bool get canActivateNow => !hasCurrentActiveLease || vacateNoticeSubmitted;

  OwnerApplicationItem copyWith({
    bool? nidReviewed,
    int? monthlyRent,
    int? proposedRent,
    String? negotiationNote,
    OwnerApplicationStatus? status,
    bool? sharePhoneBeforeApproval,
    String? ownerPhone,
    List<LeaseNegotiationMessage>? messages,
    int? createdAtMillis,
  }) =>
      OwnerApplicationItem(
        id: id,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        unitLabel: unitLabel,
        tenantId: tenantId,
        tenantName: tenantName,
        tenantOccupation: tenantOccupation,
        tenantPhone: tenantPhone,
        tenantEmail: tenantEmail,
        nidNumber: nidNumber,
        nidReviewed: nidReviewed ?? this.nidReviewed,
        tenantRating: tenantRating,
        monthlyRent: monthlyRent ?? this.monthlyRent,
        proposedRent: proposedRent ?? this.proposedRent,
        negotiationNote: negotiationNote ?? this.negotiationNote,
        submittedAtLabel: submittedAtLabel,
        status: status ?? this.status,
        requestedMoveInMonth: requestedMoveInMonth,
        hasCurrentActiveLease: hasCurrentActiveLease,
        currentLeaseEndLabel: currentLeaseEndLabel,
        vacateNoticeSubmitted: vacateNoticeSubmitted,
        sharePhoneBeforeApproval:
            sharePhoneBeforeApproval ?? this.sharePhoneBeforeApproval,
        ownerPhone: ownerPhone ?? this.ownerPhone,
        messages: messages ?? this.messages,
        createdAtMillis: createdAtMillis ?? this.createdAtMillis,
      );
}

class OwnerActiveLease {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String address;
  final String tenantId;
  final String tenantName;
  final String tenantOccupation;
  final String tenantPhone;
  final String tenantEmail;
  final String tenantNid;
  final int monthlyRent;
  final int securityDeposit;
  final int serviceCharge;
  final DateTime startDate;
  final DateTime endDate;
  final String paymentMethod;
  final int noticeDays;
  final bool vacateNoticeSubmitted;
  final bool vacateAcceptedByOwner;
  final String ownerPhone;

  const OwnerActiveLease({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.address,
    required this.tenantId,
    required this.tenantName,
    required this.tenantOccupation,
    required this.tenantPhone,
    required this.tenantEmail,
    required this.tenantNid,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.serviceCharge,
    required this.startDate,
    required this.endDate,
    required this.paymentMethod,
    required this.noticeDays,
    this.vacateNoticeSubmitted = false,
    this.vacateAcceptedByOwner = false,
    this.ownerPhone = '',
  });

  OwnerActiveLease copyWith({
    DateTime? endDate,
    bool? vacateNoticeSubmitted,
    bool? vacateAcceptedByOwner,
  }) =>
      OwnerActiveLease(
        id: id,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        address: address,
        tenantId: tenantId,
        tenantName: tenantName,
        tenantOccupation: tenantOccupation,
        tenantPhone: tenantPhone,
        tenantEmail: tenantEmail,
        tenantNid: tenantNid,
        monthlyRent: monthlyRent,
        securityDeposit: securityDeposit,
        serviceCharge: serviceCharge,
        startDate: startDate,
        endDate: endDate ?? this.endDate,
        paymentMethod: paymentMethod,
        noticeDays: noticeDays,
        vacateNoticeSubmitted:
            vacateNoticeSubmitted ?? this.vacateNoticeSubmitted,
        vacateAcceptedByOwner:
            vacateAcceptedByOwner ?? this.vacateAcceptedByOwner,
        ownerPhone: ownerPhone,
      );
}

class OwnerLeaseTemplate {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String propertyAddress;
  final int monthlyRent;
  final int securityDeposit;
  final int serviceCharge;
  final int leaseDurationMonths;
  final int noticeDays;
  final String paymentMethod;
  final bool tenantPaysUtilities;
  final bool renewalByMutualAgreement;
  // NEW UPDATE (Feedback #7 - Expanded Editable Lease Template Terms)
  final String paymentWindow;
  final String tenantPreference;
  final String houseRules;

  const OwnerLeaseTemplate({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyAddress,
    required this.monthlyRent,
    required this.securityDeposit,
    required this.serviceCharge,
    required this.leaseDurationMonths,
    required this.noticeDays,
    required this.paymentMethod,
    required this.tenantPaysUtilities,
    required this.renewalByMutualAgreement,
    this.paymentWindow = '1st to 5th',
    this.tenantPreference = 'Any',
    this.houseRules = '',
  });

  OwnerLeaseTemplate copyWith({
    int? monthlyRent,
    int? securityDeposit,
    int? serviceCharge,
    int? leaseDurationMonths,
    int? noticeDays,
    String? paymentMethod,
    bool? tenantPaysUtilities,
    bool? renewalByMutualAgreement,
    String? paymentWindow,
    String? tenantPreference,
    String? houseRules,
  }) =>
      OwnerLeaseTemplate(
        id: id,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        propertyAddress: propertyAddress,
        monthlyRent: monthlyRent ?? this.monthlyRent,
        securityDeposit: securityDeposit ?? this.securityDeposit,
        serviceCharge: serviceCharge ?? this.serviceCharge,
        leaseDurationMonths: leaseDurationMonths ?? this.leaseDurationMonths,
        noticeDays: noticeDays ?? this.noticeDays,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        tenantPaysUtilities: tenantPaysUtilities ?? this.tenantPaysUtilities,
        renewalByMutualAgreement:
            renewalByMutualAgreement ?? this.renewalByMutualAgreement,
        paymentWindow: paymentWindow ?? this.paymentWindow,
        tenantPreference: tenantPreference ?? this.tenantPreference,
        houseRules: houseRules ?? this.houseRules,
      );

  // NEW UPDATE (Mini Phase 3.2 - Firestore Template Serialization)
  Map<String, dynamic> toJson() => {
        'id': id,
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'propertyAddress': propertyAddress,
        'monthlyRent': monthlyRent,
        'securityDeposit': securityDeposit,
        'serviceCharge': serviceCharge,
        'leaseDurationMonths': leaseDurationMonths,
        'noticeDays': noticeDays,
        'paymentMethod': paymentMethod,
        'tenantPaysUtilities': tenantPaysUtilities,
        'renewalByMutualAgreement': renewalByMutualAgreement,
        'paymentWindow': paymentWindow,
        'tenantPreference': tenantPreference,
        'houseRules': houseRules,
      };

  factory OwnerLeaseTemplate.fromJson(Map<String, dynamic> json) =>
      OwnerLeaseTemplate(
        id: json['id'] as String? ?? 'tpl-${json['propertyId'] ?? ''}',
        propertyId: json['propertyId'] as String? ?? '',
        propertyTitle: json['propertyTitle'] as String? ?? '',
        propertyAddress: json['propertyAddress'] as String? ?? '',
        monthlyRent: (json['monthlyRent'] as num?)?.toInt() ?? 0,
        securityDeposit: (json['securityDeposit'] as num?)?.toInt() ?? 0,
        serviceCharge: (json['serviceCharge'] as num?)?.toInt() ?? 0,
        leaseDurationMonths:
            (json['leaseDurationMonths'] as num?)?.toInt() ?? 12,
        noticeDays: (json['noticeDays'] as num?)?.toInt() ?? 60,
        paymentMethod:
            json['paymentMethod'] as String? ?? 'bKash / Bank Transfer',
        tenantPaysUtilities: json['tenantPaysUtilities'] as bool? ?? true,
        renewalByMutualAgreement:
            json['renewalByMutualAgreement'] as bool? ?? true,
        paymentWindow: json['paymentWindow'] as String? ?? '1st to 5th',
        tenantPreference: json['tenantPreference'] as String? ?? 'Any',
        houseRules: json['houseRules'] as String? ?? '',
      );
}

class OwnerLeasesWorkspace {
  final List<OwnerActiveLease> activeLeases;
  final List<OwnerApplicationItem> applications;
  final List<OwnerLeaseTemplate> templates;

  const OwnerLeasesWorkspace({
    this.activeLeases = const [],
    this.applications = const [],
    this.templates = const [],
  });

  OwnerLeasesWorkspace copyWith({
    List<OwnerActiveLease>? activeLeases,
    List<OwnerApplicationItem>? applications,
    List<OwnerLeaseTemplate>? templates,
  }) =>
      OwnerLeasesWorkspace(
        activeLeases: activeLeases ?? this.activeLeases,
        applications: applications ?? this.applications,
        templates: templates ?? this.templates,
      );
}

class OwnerPaymentItem {
  final String id;
  final String propertyTitle;
  final String unitLabel;
  final String tenantName;
  final String tenantId;
  final int amount;
  final String rentMonth;
  final String method;
  final String submittedAt;
  final String proofDescription;
  final String reference;
  final String proofBlobId;
  final String direction;
  final OwnerPaymentStatus status;
  final String rejectionReason;

  const OwnerPaymentItem({
    required this.id,
    required this.propertyTitle,
    required this.unitLabel,
    required this.tenantName,
    required this.tenantId,
    required this.amount,
    required this.rentMonth,
    required this.method,
    required this.submittedAt,
    required this.proofDescription,
    required this.reference,
    this.proofBlobId = '',
    this.direction = 'tenantToOwner',
    required this.status,
    this.rejectionReason = '',
  });

  bool get isDepositReturn => direction == 'ownerToTenant';

  OwnerPaymentItem copyWith({
    OwnerPaymentStatus? status,
    String? rejectionReason,
  }) =>
      OwnerPaymentItem(
        id: id,
        propertyTitle: propertyTitle,
        unitLabel: unitLabel,
        tenantName: tenantName,
        tenantId: tenantId,
        amount: amount,
        rentMonth: rentMonth,
        method: method,
        submittedAt: submittedAt,
        proofDescription: proofDescription,
        reference: reference,
        proofBlobId: proofBlobId,
        direction: direction,
        status: status ?? this.status,
        rejectionReason: rejectionReason ?? this.rejectionReason,
      );
}

class OwnerReminderItem {
  final String id;
  final String title;
  final String category;
  final String propertyLabel;
  final String details;
  final DateTime date;
  final String timeLabel;
  final bool completed;

  const OwnerReminderItem({
    required this.id,
    required this.title,
    required this.category,
    required this.propertyLabel,
    required this.details,
    required this.date,
    required this.timeLabel,
    this.completed = false,
  });

  OwnerReminderItem copyWith({bool? completed}) => OwnerReminderItem(
        id: id,
        title: title,
        category: category,
        propertyLabel: propertyLabel,
        details: details,
        date: date,
        timeLabel: timeLabel,
        completed: completed ?? this.completed,
      );
}

class TenantPastLeaseRecord {
  final String propertyTitle;
  final String location;
  final String ownerName;
  final String periodLabel;
  final bool depositReturned;

  const TenantPastLeaseRecord({
    required this.propertyTitle,
    required this.location,
    required this.ownerName,
    required this.periodLabel,
    this.depositReturned = true,
  });
}

class TenantReviewRecord {
  final String ownerName;
  final String propertyContext;
  final double rating;
  final String comment;
  final String verifiedLabel;

  const TenantReviewRecord({
    required this.ownerName,
    required this.propertyContext,
    required this.rating,
    required this.comment,
    required this.verifiedLabel,
  });
}

class TenantSearchResult {
  final String id;
  final String fullName;
  final String nidNumber;
  final String occupation;
  final String area;
  final int trustScore;
  final double avgRating;
  final int completedLeases;
  final String endorsementSummary;
  final List<TenantPastLeaseRecord> completedLeaseRecords;
  final List<TenantReviewRecord> ownerReviews;

  const TenantSearchResult({
    required this.id,
    required this.fullName,
    required this.nidNumber,
    required this.occupation,
    required this.area,
    required this.trustScore,
    required this.avgRating,
    required this.completedLeases,
    required this.endorsementSummary,
    this.completedLeaseRecords = const [],
    this.ownerReviews = const [],
  });
}
