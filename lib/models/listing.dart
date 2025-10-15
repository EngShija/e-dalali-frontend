import 'listing_image.dart';
import 'user.dart';

class Listing {
  final int id;
  final int ownerId;
  final String title;
  final String description;
  final String locationAddress;
  final double? latitude;
  final double? longitude;
  final double price;
  final String propertyType;
  final String status;
  final List<ListingImage> images;
  final User? owner;

  Listing({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.locationAddress,
    this.latitude,
    this.longitude,
    required this.price,
    required this.propertyType,
    required this.status,
    this.images = const [],
    this.owner,
  });

  factory Listing.fromJson(Map<String, dynamic> json) {
    var imagesList = json['images'] as List? ?? [];
    List<ListingImage> images = imagesList.map((i) => ListingImage.fromJson(i)).toList();

    int parseInt(dynamic v, [int fallback = 0]) {
      if (v == null) return fallback;
      if (v is int) return v;
      return int.tryParse(v.toString()) ?? fallback;
    }

    double parseDouble(dynamic v, [double fallback = 0]) {
      if (v == null) return fallback;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    String parseString(dynamic v, [String fallback = '']) {
      if (v == null) return fallback;
      return v.toString();
    }

    return Listing(
      id: parseInt(json['id']),
      ownerId: parseInt(json['owner_id']),
      title: parseString(json['title'], ''),
      description: parseString(json['description'], ''),
      locationAddress: parseString(json['location_address'], ''),
      latitude: json['latitude'] != null ? parseDouble(json['latitude'], 0) : null,
      longitude: json['longitude'] != null ? parseDouble(json['longitude'], 0) : null,
      price: parseDouble(json['price'], 0),
      propertyType: parseString(json['property_type'], ''),
      status: parseString(json['status'], ''),
      images: images,
      owner: json['owner'] != null && json['owner'] is Map ? User.fromJson(json['owner']) : null,
    );
  }
}