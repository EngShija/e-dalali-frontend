import 'package:flutter/material.dart';
import '../models/listing.dart';
import '../services/api_service.dart';

class ListingProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Listing> _listings = [];
  bool _isLoading = false;

  List<Listing> get listings => _listings;
  bool get isLoading => _isLoading;

  Future<void> fetchListings() async {
    _isLoading = true;
    notifyListeners();
    try {
      _listings = await _apiService.fetchListings();
    } catch (e) {
      debugPrint('Error fetching listings: $e');
      _listings = [];
    }
    _isLoading = false;
    notifyListeners();
  }
}
