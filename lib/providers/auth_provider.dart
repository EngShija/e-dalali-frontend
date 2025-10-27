import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/user.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isAuthenticated = false;
  bool _isLoading = true;

  AuthProvider() {
    checkAuthStatus();
  }

  User? _currentUser;

  User? get currentUser => _currentUser;
  bool get isOwner {
    if (_currentUser == null) return false;
    final role = _currentUser!.role.toLowerCase();
    // direct match
    if (role == 'owner') return true;
    // some backends may set roles like 'property_owner' or 'Owner' with different casing
    if (role.contains('owner')) return true;
    // fallback: if the user has an ownerId field set (some APIs return owner_id instead of role)
    if (_currentUser!.ownerId != null && _currentUser!.ownerId! > 0) {
      return true;
    }
    return false;
  }

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();
    final token = await _apiService.getToken();
    _isAuthenticated = token != null;
    if (_isAuthenticated) {
      _currentUser = await _apiService.getUser();
      // Log current user details for debugging (role/ownerId/id)
      try {
        print(
            'AuthProvider.checkAuthStatus: currentUser role=${_currentUser?.role ?? 'null'}, ownerId=${_currentUser?.ownerId ?? 'null'}, id=${_currentUser?.id ?? 'null'}');
      } catch (_) {}
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<dynamic> login(String email, String password) async {
    // Delegate to ApiService.login which returns a structured Map
    final Map<String, dynamic> result =
        await _apiService.login(email, password);
    if (result['success'] == true) {
      _isAuthenticated = true;
      // refresh current user
      _currentUser = await _apiService.getUser();
      // Log current user details for debugging (role/ownerId/id)
      try {
        print(
            'AuthProvider.login: currentUser role=${_currentUser?.role ?? 'null'}, ownerId=${_currentUser?.ownerId ?? 'null'}, id=${_currentUser?.id ?? 'null'}');
      } catch (_) {}
      notifyListeners();
      return true;
    }
    // Return the whole result so UI can inspect `errors` for field-level messages
    return result;
  }

  Future<dynamic> register(String name, String email, String password,
      String passwordConfirmation, String role,
      {String? bankAccountNumber, String? mobileMoneyNumber}) async {
    final Map<String, dynamic> result = await _apiService.register(
      name,
      email,
      password,
      passwordConfirmation,
      role,
      bankAccountNumber: bankAccountNumber,
      mobileMoneyNumber: mobileMoneyNumber,
    );
    if (result['success'] == true) {
      _isAuthenticated = true;
      // refresh current user
      _currentUser = await _apiService.getUser();
      // Log current user details for debugging (role/ownerId/id)
      try {
        print(
            'AuthProvider.register: currentUser role=${_currentUser?.role ?? 'null'}, ownerId=${_currentUser?.ownerId ?? 'null'}, id=${_currentUser?.id ?? 'null'}');
      } catch (_) {}
      notifyListeners();
      return true;
    }
    // Return the whole result so UI can inspect `errors` for field-level messages
    return result;
  }

  void logout() async {
    await _apiService.logout();
    _isAuthenticated = false;
    notifyListeners();
  }

  Future<dynamic> updateProfile({required String name}) async {
    final res = await _apiService.updateProfile(name: name);
    if (res['success'] == true) {
      _currentUser = await _apiService.getUser();
      notifyListeners();
      return true;
    }
    return res['message'] ?? res;
  }

  Future<dynamic> changePassword(
      String currentPassword, String newPassword) async {
    final res = await _apiService.changePassword(currentPassword, newPassword);
    if (res['success'] == true) return true;
    return res['message'] ?? res;
  }
}
