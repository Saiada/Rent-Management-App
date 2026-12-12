class OwnerSummary {
  final String id;
  final String name;
  final String nidNumber;
  final String area;
  final int propertyCount;
  final double rating;
  final int reviewCount;

  const OwnerSummary({
    required this.id,
    required this.name,
    required this.nidNumber,
    required this.area,
    required this.propertyCount,
    required this.rating,
    required this.reviewCount,
  });
}

class OwnerReviewItem {
  final String authorName;
  final String contextLabel;
  final double rating;
  final String text;
  final String verifiedLabel;

  const OwnerReviewItem({
    required this.authorName,
    required this.contextLabel,
    required this.rating,
    required this.text,
    required this.verifiedLabel,
  });
}

class OwnerPropertyItem {
  final String id;
  final String title;
  final String address;
  final String rentLabel;

  const OwnerPropertyItem({
    required this.id,
    required this.title,
    required this.address,
    required this.rentLabel,
  });
}

class OwnerProfileData {
  final String id;
  final String name;
  final String nidNumber;
  final String area;
  final double rating;
  final int reviewCount;
  final String memberSinceLabel;
  final String responseRateLabel;
  final List<OwnerPropertyItem> properties;
  final List<OwnerReviewItem> reviews;

  const OwnerProfileData({
    required this.id,
    required this.name,
    required this.nidNumber,
    required this.area,
    required this.rating,
    required this.reviewCount,
    required this.memberSinceLabel,
    required this.responseRateLabel,
    required this.properties,
    required this.reviews,
  });
}