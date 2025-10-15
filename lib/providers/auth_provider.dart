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
  bool get isOwner => _currentUser?.role == 'owner';

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();
    final token = await _apiService.getToken();
    _isAuthenticated = token != null;
    if (_isAuthenticated) {
      _currentUser = await _apiService.getUser();
    }
    _isLoading = false;
    notifyListeners();
  }

  // Future<dynamic> login(String email, String password) async {
  //   final Map<String, dynamic> result = await _apiService.login(email, password);
  //   if (result['success'] == true) {
  //     _isAuthenticated = true;
  //     _currentUser = await _apiService.getUser();
  //     notifyListeners();
  //     return true;
  //   }
  //   // Return the whole result so UI can inspect `errors` for field-level messages
  //   return result;
  // }

  Future<dynamic> login(String email, String password) async {
    // Delegate to ApiService.login which returns a structured Map
    final Map<String, dynamic> result = await _apiService.login(email, password);
    if (result['success'] == true) {
      _isAuthenticated = true;
      // refresh current user
      _currentUser = await _apiService.getUser();
      notifyListeners();
      return true;
    }
    // Return the whole result so UI can inspect `errors` for field-level messages
    return result;
  }

  Future<dynamic> register(String name, String email, String password, String passwordConfirmation, String role, {String? bankAccountNumber, String? mobileMoneyNumber}) async {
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

  Future<dynamic> changePassword(String currentPassword, String newPassword) async {
    final res = await _apiService.changePassword(currentPassword, newPassword);
    if (res['success'] == true) return true;
    return res['message'] ?? res;
  }
}