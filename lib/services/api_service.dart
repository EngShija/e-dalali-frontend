import 'dart:convert';

import 'package:flutter/foundation.dart' as foundation;
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import '../models/listing.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io' show File;

class ApiService {
  // Use 10.0.2.2 for Android emulator, localhost for iOS simulator, or your LAN IP for real devices
  // For Flutter web we use the page origin so CORS requests originate from the same host.
  static String get defaultBaseUrl {
    if (foundation.kIsWeb) {
      // For web dev we want to hit the backend server directly (localhost:8000)
      // to avoid sending requests to the flutter web dev server port.
      return 'http://localhost:8000/api';
    } else {
      // Android emulator -> 10.0.2.2, iOS simulator -> localhost
      return 'http://10.0.2.2:8000/api';
    }
  }

  // LISTING SERVICE
  Future<List<Listing>> fetchListings() async {
    final token = await getToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/listings'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          print('fetchListings: 200 response with empty body');
          return [];
        }
        final List<dynamic> listingsJson = jsonDecode(response.body);
        return listingsJson.map((j) => Listing.fromJson(j)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching listings: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> createListing({
    required String title,
    required String description,
    required String locationAddress,
    double? latitude,
    double? longitude,
    required double price,
    required String propertyType,
  }) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }

    final body = {
      'title': title,
      'description': description,
      'location_address': locationAddress,
      'latitude': latitude,
      'longitude': longitude,
      'price': price,
      'property_type': propertyType,
    };

    // Check current user and log for debugging. Only add owner_id when the user has role 'owner'.
    try {
      final user = await getUser();
      if (user != null) {
        print('createListing current user: id=${user.id}, role=${user.role}');
        if (user.role == 'owner') {
          // Some backends require owner_id even if token is present; add it only for owner users
          body['owner_id'] = user.id;
          print('createListing injecting owner_id=${user.id}');
        } else {
          print(
              'createListing not injecting owner_id since user.role=${user.role}');
        }
      } else {
        print('createListing current user: null');
      }
    } catch (e) {
      print('createListing getUser error: $e');
    }

    try {
      print('createListing request body: ${jsonEncode(body)}');
      final response = await http.post(
        Uri.parse('$baseUrl/listings'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      }
      // debug: log server error bodies for easier debugging (500, etc.)
      if (response.statusCode >= 500) {
        print(
            'createListing server error ${response.statusCode}: ${response.body}');
      }
      // handle validation errors
      if (response.statusCode == 422) {
        print('createListing validation failed (422): ${response.body}');
        final err = jsonDecode(response.body);
        return {
          'success': false,
          'errors': err['errors'] ?? {},
          'message': err['message'] ?? 'Validation failed'
        };
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateListing(
      int id, Map<String, dynamic> updates) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      // Check current user for debugging and inject owner_id only for owners if needed
      try {
        final user = await getUser();
        if (user != null) {
          // Log user for debugging but do not inject owner_id into updates.
          // Owner should be inferred server-side from the auth token.
          print('updateListing current user: id=${user.id}, role=${user.role}');
        } else {
          print('updateListing current user: null');
        }
      } catch (e) {
        print('updateListing getUser error: $e');
      }
      print('updateListing request id=$id body: ${jsonEncode(updates)}');
      final response = await http.put(
        Uri.parse('$baseUrl/listings/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(updates),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      }
      if (response.statusCode >= 500) {
        print(
            'updateListing server error ${response.statusCode}: ${response.body}');
      }
      if (response.statusCode == 422) {
        print('updateListing validation failed (422): ${response.body}');
        final err = jsonDecode(response.body);
        return {
          'success': false,
          'errors': err['errors'] ?? {},
          'message': err['message'] ?? 'Validation failed'
        };
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> deleteListing(int id) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/listings/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) return {'success': true};
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // BOOKINGS
  Future<Map<String, dynamic>> createBooking({
    required int listingId,
    required String startDate,
    required String endDate,
    int guests = 1,
    String? paymentMethod,
    String? propertyType,
    String? paymentMode, // e.g., 'per_night' or 'monthly'
  }) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    // Backend expects: listing_id, start_date (Y-m-d), end_date (Y-m-d)
    final body = {
      'listing_id': listingId,
      'start_date': startDate,
      'end_date': endDate,
    };
    // include optional fields when provided (keeps backward compatibility)
    if (guests > 0) body['guests'] = guests;
    if (paymentMethod != null) body['payment_method'] = paymentMethod;
    if (propertyType != null) body['property_type'] = propertyType;
    if (paymentMode != null) body['payment_mode'] = paymentMode;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/bookings'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      final code = response.statusCode;
      dynamic bodyJson;
      try {
        bodyJson = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      } catch (e) {
        bodyJson = null;
      }

      if (code == 201 || code == 200) {
        return {
          'success': true,
          'statusCode': code,
          'data': bodyJson,
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Booking created')
              : 'Booking created'
        };
      }

      // Validation errors (422)
      if (code == 422) {
        return {
          'success': false,
          'statusCode': code,
          'errors': bodyJson is Map && bodyJson.containsKey('errors')
              ? bodyJson['errors']
              : {},
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Validation failed')
              : 'Validation failed'
        };
      }

      // Conflict - overlapping booking (409)
      if (code == 409) {
        return {
          'success': false,
          'statusCode': code,
          'message': bodyJson is Map
              ? (bodyJson['message'] ??
                  'Listing already booked for selected dates')
              : 'Listing already booked for selected dates'
        };
      }

      // Forbidden (403) or Not Found (404)
      if (code == 403 || code == 404) {
        return {
          'success': false,
          'statusCode': code,
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? response.body)
              : response.body
        };
      }

      // Other errors
      return {'success': false, 'statusCode': code, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<List<Listing>> fetchOwnerListings({int page = 1}) async {
    final token = await getToken();
    if (token == null) return [];
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/owner/listings?page=$page'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          print('fetchOwnerListings: 200 response with empty body');
          return [];
        }
        final decoded = jsonDecode(response.body);
        final List<dynamic> listingsJson =
            decoded is Map ? (decoded['data'] ?? []) : decoded;
        return listingsJson.map((j) => Listing.fromJson(j)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching owner listings: $e');
      return [];
    }
  }

  // Fetch listings filtered by owner id (useful when backend supports owner_id query param)
  Future<List<Listing>> fetchListingsByOwner(int ownerId,
      {int page = 1}) async {
    final token = await getToken();
    if (token == null) return [];
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/listings?owner_id=$ownerId&page=$page'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          print('fetchListingsByOwner: 200 response with empty body');
          return [];
        }
        final body = jsonDecode(response.body);
        final List<dynamic> listingsJson =
            body is List ? body : (body['data'] ?? body);
        return listingsJson.map((j) => Listing.fromJson(j)).toList();
      } else {
        print(
            'fetchListingsByOwner received ${response.statusCode}: ${response.body}');
      }
      return [];
    } catch (e) {
      print('Error fetching listings by owner: $e');
      return [];
    }
  }

  Future<Listing?> getListing(int id) async {
    final token = await getToken();
    if (token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/listings/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          print('getListing: 200 response with empty body');
          return null;
        }
        final decoded = jsonDecode(response.body);
        final item = decoded is Map && decoded.containsKey('data')
            ? decoded['data']
            : decoded;
        return Listing.fromJson(item);
      }
      return null;
    } catch (e) {
      print('Error getting listing: $e');
      return null;
    }
  }

  final String baseUrl = defaultBaseUrl;

  final storage = const FlutterSecureStorage();

  // AUTH SERVICE
  Future<Map<String, dynamic>> register(String name, String email,
      String password, String passwordConfirmation, String role,
      {String? bankAccountNumber, String? mobileMoneyNumber}) async {
    try {
      final body = {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'role': role,
      };
      if (role == 'owner') {
        // include owner-specific fields if provided
        if (bankAccountNumber != null) {
          body['bank_account_number'] = bankAccountNumber;
        }
        if (mobileMoneyNumber != null) {
          body['mobile_money_number'] = mobileMoneyNumber;
        }
      }

      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode == 200) {
        // Accept 200 as success
        final data = jsonDecode(response.body);
        final token = data['token'] ?? data['access_token'];
        if (token != null) {
          await storage.write(key: 'auth_token', value: token);
          return {'success': true, 'token': token, 'user': data['user']};
        }
        return {'success': false, 'message': 'No token in response'};
      } else {
        // Return error message and field errors from backend if available (Laravel 422 structure)
        final error = jsonDecode(response.body);
        if (response.statusCode == 422 &&
            error is Map &&
            error.containsKey('errors')) {
          final errors = error['errors'] as Map<String, dynamic>;
          return {
            'success': false,
            'errors': errors,
            'message': error['message'] ?? 'Validation failed'
          };
        }
        return {
          'success': false,
          'message': error is Map
              ? (error['message'] ?? jsonEncode(error))
              : response.body
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data['token'] ?? data['access_token'];
        if (token != null) {
          await storage.write(key: 'auth_token', value: token);
          return {'success': true, 'token': token, 'data': data};
        }
        return {'success': false, 'message': 'No token in response'};
      } else {
        // Try to parse error body and return structured validation errors when present
        try {
          final error = jsonDecode(response.body);
          // Log 422 body for easier debugging in browser console
          if (response.statusCode == 422) {
            print('login validation failed (422): ${response.body}');
          } else {
            print('login failed (${response.statusCode}): ${response.body}');
          }
          if (response.statusCode == 422 &&
              error is Map &&
              error.containsKey('errors')) {
            final errors = error['errors'] as Map<String, dynamic>;
            return {
              'success': false,
              'errors': errors,
              'message': error['message'] ?? 'Validation failed'
            };
          }
          return {
            'success': false,
            'message': error is Map
                ? (error['message'] ?? jsonEncode(error))
                : response.body
          };
        } catch (e) {
          // Could not parse JSON body
          print('login error parsing body: $e -- raw: ${response.body}');
          return {'success': false, 'message': response.body};
        }
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<void> logout() async {
    await storage.delete(key: 'auth_token');
  }

  Future<String?> getToken() async {
    return await storage.read(key: 'auth_token');
  }

  Future<User?> getUser() async {
    final token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final userJson = (decoded is Map && decoded.containsKey('data'))
            ? decoded['data']
            : decoded;
        // some APIs return { user: {...} }
        if (userJson is Map && userJson.containsKey('user')) {
          return User.fromJson(userJson['user']);
        }
        return User.fromJson(userJson as Map<String, dynamic>);
      }
      // Non-200 response - log details for debugging
      try {
        String maskToken(String t) {
          if (t.length <= 10) return t;
          return '${t.substring(0, 6)}...${t.substring(t.length - 4)}';
        }

        print(
            'ApiService.getUser: GET $baseUrl/user returned ${response.statusCode}');
        print('ApiService.getUser: token=${maskToken(token)}');
        print('ApiService.getUser: body=${response.body}');
      } catch (_) {}
      return null;
    } catch (e) {
      // Optionally log error
      print('Error fetching user: $e');
      return null;
    }
  }

  // Fetch a user by id (used to resolve owner details when listing doesn't embed owner)
  Future<User?> fetchUserById(int id) async {
    final token = await getToken();
    if (token == null) return null;
    // Try several common endpoints to be tolerant of backend route variations.
    final candidates = <Uri>[
      Uri.parse('$baseUrl/users/$id'),
      Uri.parse('$baseUrl/user/$id'),
      Uri.parse('$baseUrl/users/show/$id'),
      Uri.parse('$baseUrl/profile/$id'),
      Uri.parse('$baseUrl/users?id=$id'),
    ];
    for (final uri in candidates) {
      try {
        final response = await http.get(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
        if (response.statusCode == 200) {
          try {
            final decoded = jsonDecode(response.body);
            final userJson = decoded is Map && decoded.containsKey('data')
                ? decoded['data']
                : decoded;
            return User.fromJson(userJson as Map<String, dynamic>);
          } catch (e) {
            print('fetchUserById: failed to parse body from $uri: $e');
            return null;
          }
        }
        // If 405 Method Not Allowed or 404, try next candidate. Log 405 for debugging.
        if (response.statusCode == 405) {
          print(
              'fetchUserById: $uri returned 405 Method Not Allowed; trying next candidate');
        }
      } catch (e) {
        print('Error fetching user by uri $uri: $e');
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> updateProfile({required String name}) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/user'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'name': name}),
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      }
      if (response.statusCode == 422) {
        final err = jsonDecode(response.body);
        return {
          'success': false,
          'errors': err['errors'] ?? {},
          'message': err['message'] ?? 'Validation failed'
        };
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> changePassword(
      String currentPassword, String newPassword) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/user/change-password'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(
            {'current_password': currentPassword, 'new_password': newPassword}),
      );
      if (response.statusCode == 200) return {'success': true};
      if (response.statusCode == 422) {
        final err = jsonDecode(response.body);
        return {
          'success': false,
          'errors': err['errors'] ?? {},
          'message': err['message'] ?? 'Validation failed'
        };
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Upload multiple images for a listing
  Future<Map<String, dynamic>> uploadListingImages(
      int listingId, List<XFile> images) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final uri = Uri.parse('$baseUrl/listings/$listingId/images');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      // Attach files
      for (var i = 0; i < images.length; i++) {
        final xfile = images[i];
        if (foundation.kIsWeb) {
          final bytes = await xfile.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('images[]', bytes,
              filename: xfile.name));
        } else {
          final file = File(xfile.path);
          request.files
              .add(await http.MultipartFile.fromPath('images[]', file.path));
        }
      }
      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return {'success': true, 'data': jsonDecode(resp.body)};
      }
      if (resp.statusCode == 422) {
        final err = jsonDecode(resp.body);
        return {
          'success': false,
          'errors': err['errors'] ?? {},
          'message': err['message'] ?? 'Validation failed'
        };
      }
      return {'success': false, 'message': resp.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Delete a listing image by id
  Future<Map<String, dynamic>> deleteListingImage(int imageId) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/listing-images/$imageId'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) return {'success': true};
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Initiate a mobile money payment (Tanzania providers)
  // Expects: listing_id, amount, phone, provider (e.g., 'vodacom', 'airtel', 'tigo')
  Future<Map<String, dynamic>> initiateMobilePayment({
    required int listingId,
    required double amount,
    required String phone,
    required String provider,
    int? bookingId,
  }) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    // Normalize phone to a Tanzanian E.164-like format without '+' (e.g. 2557xxxxxxxx)
    final normalizedPhone = (() {
      try {
        var s = phone.trim();
        // keep plus for now then remove it
        if (s.startsWith('+')) s = s.substring(1);
        // remove non-digits
        s = s.replaceAll(RegExp(r'\D'), '');
        // drop leading 0
        if (s.startsWith('0')) s = s.substring(1);
        // ensure country code
        if (!s.startsWith('255')) {
          // if local 9-digit number like 7xxxxxxxx, prepend 255
          if (s.length == 9 || s.length == 8 || s.length == 7) s = '255' + s;
        }
        return s;
      } catch (_) {
        return phone;
      }
    })();

    final body = {
      'listing_id': listingId,
      'amount': amount,
      'phone': normalizedPhone,
      'provider': provider,
    };
    if (bookingId != null) body['booking_id'] = bookingId;
    try {
      // Debug: log request details so we can diagnose missing STK push issues
      try {
        print('ApiService.initiateMobilePayment request: ${jsonEncode(body)}');
      } catch (_) {}
      // Use ClickPesa mobile endpoint
      final response = await http.post(
        Uri.parse('$baseUrl/payments/clickpesa/mobile'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      // Debug: log response for troubleshooting
      try {
        print(
            'ApiService.initiateMobilePayment response: ${response.statusCode} ${response.body}');
      } catch (_) {}
      final code = response.statusCode;
      dynamic bodyJson;
      try {
        bodyJson = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      } catch (_) {
        bodyJson = null;
      }
      if (code == 200 || code == 201) {
        return {
          'success': true,
          'statusCode': code,
          'data': bodyJson,
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Payment initiated')
              : 'Payment initiated'
        };
      }
      if (code == 422) {
        return {
          'success': false,
          'statusCode': code,
          'errors': bodyJson is Map ? (bodyJson['errors'] ?? {}) : {},
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Validation failed')
              : 'Validation failed'
        };
      }
      return {'success': false, 'statusCode': code, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Initiate a bank transfer/payment request. Backend may respond with account details or a payment reference.
  Future<Map<String, dynamic>> initiateBankPayment({
    required int listingId,
    required double amount,
    required String accountName,
    required String accountNumber,
    required String bankName,
    int? bookingId,
  }) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    final body = {
      'listing_id': listingId,
      'amount': amount,
      'account_name': accountName,
      'account_number': accountNumber,
      'bank_name': bankName,
    };
    if (bookingId != null) body['booking_id'] = bookingId;
    try {
      // Use ClickPesa bank endpoint
      final response = await http.post(
        Uri.parse('$baseUrl/payments/clickpesa/bank'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      final code = response.statusCode;
      dynamic bodyJson;
      try {
        bodyJson = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      } catch (_) {
        bodyJson = null;
      }
      if (code == 200 || code == 201) {
        return {
          'success': true,
          'statusCode': code,
          'data': bodyJson,
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Bank payment initiated')
              : 'Bank payment initiated'
        };
      }
      if (code == 422) {
        return {
          'success': false,
          'statusCode': code,
          'errors': bodyJson is Map ? (bodyJson['errors'] ?? {}) : {},
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Validation failed')
              : 'Validation failed'
        };
      }
      return {'success': false, 'statusCode': code, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Create a transaction record (used for cash payments where payment occurs offline)
  // Expects: booking_id, amount, payment_method, status
  Future<Map<String, dynamic>> createTransaction({
    required int bookingId,
    required double amount,
    required String paymentMethod,
    String status = 'pending',
    int? userId,
    String? reference,
    String? type,
    String? description,
  }) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }

    final body = {
      'booking_id': bookingId,
      'amount': amount,
      'payment_method': paymentMethod,
      'status': status,
    };
    if (userId != null) body['user_id'] = userId;
    if (reference != null) body['reference'] = reference;
    if (type != null) body['type'] = type;
    if (description != null) body['description'] = description;

    try {
      // Debug: log transaction creation request
      try {
        print('ApiService.createTransaction request: ${jsonEncode(body)}');
      } catch (_) {}

      final response = await http.post(
        Uri.parse('$baseUrl/transactions'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      // Debug: log response
      try {
        print(
            'ApiService.createTransaction response: ${response.statusCode} ${response.body}');
      } catch (_) {}

      if (response.statusCode == 201 || response.statusCode == 200) {
        dynamic data;
        try {
          data = response.body.isNotEmpty ? jsonDecode(response.body) : null;
        } catch (_) {
          data = null;
        }
        return {'success': true, 'data': data};
      }

      if (response.statusCode == 422) {
        final err = jsonDecode(response.body);
        return {
          'success': false,
          'errors': err['errors'] ?? {},
          'message': err['message'] ?? 'Validation failed'
        };
      }

      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Fetch transactions for the authenticated user (paginated)
  Future<Map<String, dynamic>> fetchTransactions({int page = 1}) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/transactions?page=$page'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        dynamic bodyJson;
        try {
          bodyJson =
              response.body.isNotEmpty ? jsonDecode(response.body) : null;
        } catch (_) {
          bodyJson = null;
        }
        return {'success': true, 'data': bodyJson};
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Fetch a transaction by id
  Future<Map<String, dynamic>> getTransaction(int id) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/transactions/$id'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Fetch transaction by reference string (if backend supports it)
  Future<Map<String, dynamic>> getTransactionByRef(String reference) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/transactions?reference=$reference'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': jsonDecode(response.body)};
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Fetch bookings for the authenticated owner
  Future<Map<String, dynamic>> fetchOwnerBookings({int page = 1}) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/owner/bookings?page=$page'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        dynamic bodyJson;
        try {
          bodyJson =
              response.body.isNotEmpty ? jsonDecode(response.body) : null;
        } catch (_) {
          bodyJson = null;
        }
        return {'success': true, 'data': bodyJson};
      }
      return {'success': false, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Initiate a Flutterwave checkout on the backend. Backend should return a JSON with { checkout_url }
  Future<Map<String, dynamic>> initiateFlutterwavePayment({
    required int listingId,
    required double amount,
    required String customerEmail,
    String? currency = 'TZS',
    String? redirectUrl, // optional return URL
  }) async {
    final token = await getToken();
    if (token == null) {
      return {'success': false, 'message': 'Not authenticated'};
    }
    final body = {
      'listing_id': listingId,
      'amount': amount,
      'currency': currency,
      'customer_email': customerEmail,
    };
    if (redirectUrl != null) body['redirect_url'] = redirectUrl;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/payments/flutterwave'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      final code = response.statusCode;
      dynamic bodyJson;
      try {
        bodyJson = response.body.isNotEmpty ? jsonDecode(response.body) : null;
      } catch (_) {
        bodyJson = null;
      }
      if (code == 200 || code == 201) {
        return {
          'success': true,
          'statusCode': code,
          'data': bodyJson,
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Checkout created')
              : 'Checkout created'
        };
      }
      if (code == 422) {
        return {
          'success': false,
          'statusCode': code,
          'errors': bodyJson is Map ? (bodyJson['errors'] ?? {}) : {},
          'message': bodyJson is Map
              ? (bodyJson['message'] ?? 'Validation failed')
              : 'Validation failed'
        };
      }
      return {'success': false, 'statusCode': code, 'message': response.body};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
