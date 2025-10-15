class ListingImage {
  final int id;
  final int listingId;
  final String imageUrl;

  ListingImage({
    required this.id,
    required this.listingId,
    required this.imageUrl,
  });

  factory ListingImage.fromJson(Map<String, dynamic> json) {
    return ListingImage(
      id: json['id'],
      listingId: json['listing_id'],
      imageUrl: json['image_url'],
    );
  }
}