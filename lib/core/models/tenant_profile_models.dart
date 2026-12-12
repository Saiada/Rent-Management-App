class OwnerReview {
  final String authorName;
  final String authorContextLabel;
  final double rating;
  final String text;
  final String verifiedLabel;

  const OwnerReview({
    required this.authorName,
    required this.authorContextLabel,
    required this.rating,
    required this.text,
    required this.verifiedLabel,
  });
}

class TenantProfileData {
  final String occupation;
  final String location;
  final int onTimePayCount;
  final int totalCycles;
  final double unitCareRating;
  final String unitCareLabel;
  final String depositBackLabel;
  final String activeAgreementTitle;
  final String activeAgreementAddress;
  final String activeAgreementSinceLabel;
  final List<OwnerReview> reviews;

  const TenantProfileData({
    required this.occupation,
    required this.location,
    required this.onTimePayCount,
    required this.totalCycles,
    required this.unitCareRating,
    required this.unitCareLabel,
    required this.depositBackLabel,
    required this.activeAgreementTitle,
    required this.activeAgreementAddress,
    required this.activeAgreementSinceLabel,
    required this.reviews,
  });
}