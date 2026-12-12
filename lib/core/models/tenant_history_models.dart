enum PaymentStatusKind { pending, approved, cashConfirmed }

class ActiveLeaseInfo {
  final String title;
  final String address;
  final String landlordName;
  final double landlordRating;
  final String photoUrl;
  final int monthlyRent;
  final int escrowDeposit;
  final DateTime leaseStart;
  final DateTime leaseEnd;

  const ActiveLeaseInfo({
    required this.title,
    required this.address,
    required this.landlordName,
    required this.landlordRating,
    required this.photoUrl,
    required this.monthlyRent,
    required this.escrowDeposit,
    required this.leaseStart,
    required this.leaseEnd,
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

  const PaymentHistoryItem({
    required this.id,
    required this.amountLabel,
    required this.dateLabel,
    required this.methodLabel,
    required this.isCash,
    required this.status,
  });
}

// NEW UPDATE (Requested Lease Panel)
enum LeaseRequestStatus { pending, negotiating, cancelled, approved, rejected }

class RequestedLeaseItem {
  final String id;
  final String propertyId;
  final String propertyTitle;
  final String address;
  final String ownerId;
  final String landlordName;
  final int monthlyRent;
  final String requestedAtLabel;
  final String? note;
  final LeaseRequestStatus status;

  const RequestedLeaseItem({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.address,
    required this.ownerId,
    required this.landlordName,
    required this.monthlyRent,
    required this.requestedAtLabel,
    this.note,
    this.status = LeaseRequestStatus.pending,
  });

  bool get canCancel =>
      status == LeaseRequestStatus.pending ||
      status == LeaseRequestStatus.negotiating;

  RequestedLeaseItem copyWith({
    LeaseRequestStatus? status,
    String? note,
  }) =>
      RequestedLeaseItem(
        id: id,
        propertyId: propertyId,
        propertyTitle: propertyTitle,
        address: address,
        ownerId: ownerId,
        landlordName: landlordName,
        monthlyRent: monthlyRent,
        requestedAtLabel: requestedAtLabel,
        note: note ?? this.note,
        status: status ?? this.status,
      );
}

class TenantHistoryData {
  final ActiveLeaseInfo? activeLease;
  final List<PastTenancy> pastTenancies;
  final List<PaymentHistoryItem> payments;
  // NEW UPDATE (Requested Lease Panel)
  final List<RequestedLeaseItem> requestedLeases;

  const TenantHistoryData({
    this.activeLease,
    this.pastTenancies = const [],
    this.payments = const [],
    this.requestedLeases = const [],
  });

  TenantHistoryData copyWith({
    ActiveLeaseInfo? activeLease,
    List<PastTenancy>? pastTenancies,
    List<PaymentHistoryItem>? payments,
    List<RequestedLeaseItem>? requestedLeases,
  }) =>
      TenantHistoryData(
        activeLease: activeLease ?? this.activeLease,
        pastTenancies: pastTenancies ?? this.pastTenancies,
        payments: payments ?? this.payments,
        requestedLeases: requestedLeases ?? this.requestedLeases,
      );
}