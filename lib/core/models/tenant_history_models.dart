// NEW UPDATE (Mini Phase 4.1 - Negotiation thread model)
import 'application_model.dart';

enum PaymentStatusKind { pending, approved, cashConfirmed, rejected }

class ActiveLeaseInfo {
  final String agreementId;
  final String propertyId;
  final String title;
  final String address;
  final String ownerId;
  final String landlordName;
  final String ownerPhone;
  final double landlordRating;
  final String photoUrl;
  final int monthlyRent;
  final int serviceCharge;
  final int escrowDeposit;
  final DateTime leaseStart;
  final DateTime leaseEnd;
  final int noticeDays;
  final String paymentMethod;
  final bool vacateAcceptedByOwner;

  const ActiveLeaseInfo({
    this.agreementId = '',
    this.propertyId = '',
    required this.title,
    required this.address,
    this.ownerId = '',
    required this.landlordName,
    this.ownerPhone = '',
    required this.landlordRating,
    required this.photoUrl,
    required this.monthlyRent,
    this.serviceCharge = 0,
    required this.escrowDeposit,
    required this.leaseStart,
    required this.leaseEnd,
    this.noticeDays = 60,
    this.paymentMethod = 'bKash / Bank Transfer',
    this.vacateAcceptedByOwner = false,
  });

  int get totalMonths =>
      (leaseEnd.year - leaseStart.year) * 12 +
      leaseEnd.month -
      leaseStart.month;
}

class PastTenancy {
  final String title;
  final String address;
  final String periodLabel;
  final String durationLabel;
  final bool depositReturned;

  const PastTenancy({
    required this.title,
    required this.address,
    required this.periodLabel,
    required this.durationLabel,
    required this.depositReturned,
  });
}

class PaymentHistoryItem {
  final String id;
  final String amountLabel;
  final String dateLabel;
  final String methodLabel;
  final bool isCash;
  final PaymentStatusKind status;
  final String rejectionReason;

  const PaymentHistoryItem({
    required this.id,
    required this.amountLabel,
    required this.dateLabel,
    required this.methodLabel,
    required this.isCash,
    required this.status,
    this.rejectionReason = '',
  });
}

// NEW UPDATE (Requested Lease Panel)
// UPDATED SECTION (Mini Phase 2.1 - Counter-offer, Move-In Month & Vacate Notice)
enum LeaseRequestStatus {
  pending,
  negotiating,
  counterOffer,
  ownerApproved,
  cancelled,
  approved,
  completed,
  rejected,
}

class RequestedLeaseItem {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String address;
  final String ownerId;
  final String landlordName;
  final String ownerPhone;
  final int monthlyRent;
  final String requestedAtLabel;
  final String? note;
  final LeaseRequestStatus status;
  // NEW UPDATE (Mini Phase 2.1 - Advance Move-In & Counter-Offer)
  final String requestedMoveInMonth;
  final int? counterOfferRent;
  final String? counterOfferNote;
  // NEW UPDATE (Mini Phase 4.1 - Phone Privacy & Negotiation Thread)
  final bool sharePhoneBeforeApproval;
  final List<LeaseNegotiationMessage> messages;
  final int createdAtMillis;

  const RequestedLeaseItem({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.address,
    required this.ownerId,
    required this.landlordName,
    this.ownerPhone = '',
    required this.monthlyRent,
    required this.requestedAtLabel,
    this.note,
    this.status = LeaseRequestStatus.pending,
    this.requestedMoveInMonth = 'Immediate',
    this.counterOfferRent,
    this.counterOfferNote,
    this.sharePhoneBeforeApproval = false,
    this.messages = const [],
    this.createdAtMillis = 0,
  });

  // UPDATED SECTION (Mini Phase 2.1 - Counter-offer cancellable)
  bool get canCancel =>
      status == LeaseRequestStatus.pending ||
      status == LeaseRequestStatus.negotiating ||
      status == LeaseRequestStatus.counterOffer ||
      status == LeaseRequestStatus.ownerApproved;

  RequestedLeaseItem copyWith({
    LeaseRequestStatus? status,
    String? ownerPhone,
    String? note,
    String? requestedMoveInMonth,
    int? counterOfferRent,
    String? counterOfferNote,
    bool? sharePhoneBeforeApproval,
    List<LeaseNegotiationMessage>? messages,
    int? createdAtMillis,
  }) =>
      RequestedLeaseItem(
        id: id,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        address: address,
        ownerId: ownerId,
        landlordName: landlordName,
        ownerPhone: ownerPhone ?? this.ownerPhone,
        monthlyRent: monthlyRent,
        requestedAtLabel: requestedAtLabel,
        note: note ?? this.note,
        status: status ?? this.status,
        requestedMoveInMonth: requestedMoveInMonth ?? this.requestedMoveInMonth,
        counterOfferRent: counterOfferRent ?? this.counterOfferRent,
        counterOfferNote: counterOfferNote ?? this.counterOfferNote,
        sharePhoneBeforeApproval:
            sharePhoneBeforeApproval ?? this.sharePhoneBeforeApproval,
        messages: messages ?? this.messages,
        createdAtMillis: createdAtMillis ?? this.createdAtMillis,
      );
}

class TenantHistoryData {
  final ActiveLeaseInfo? activeLease;
  final List<PastTenancy> pastTenancies;
  final List<PaymentHistoryItem> payments;
  // NEW UPDATE (Requested Lease Panel)
  final List<RequestedLeaseItem> requestedLeases;
  // NEW UPDATE (Mini Phase 2.1 - 2-Month Vacate Notice state)
  final bool vacateNoticeSubmitted;

  const TenantHistoryData({
    this.activeLease,
    this.pastTenancies = const [],
    this.payments = const [],
    this.requestedLeases = const [],
    this.vacateNoticeSubmitted = false,
  });

  TenantHistoryData copyWith({
    ActiveLeaseInfo? activeLease,
    List<PastTenancy>? pastTenancies,
    List<PaymentHistoryItem>? payments,
    List<RequestedLeaseItem>? requestedLeases,
    bool? vacateNoticeSubmitted,
  }) =>
      TenantHistoryData(
        activeLease: activeLease ?? this.activeLease,
        pastTenancies: pastTenancies ?? this.pastTenancies,
        payments: payments ?? this.payments,
        requestedLeases: requestedLeases ?? this.requestedLeases,
        vacateNoticeSubmitted:
            vacateNoticeSubmitted ?? this.vacateNoticeSubmitted,
      );
}