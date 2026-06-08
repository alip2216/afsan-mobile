import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';
import 'package:afsan_mobile/core/network/api_service.dart';
import 'package:afsan_mobile/features/auth/services/user_model.dart';
import 'package:afsan_mobile/core/constants/api_endpoints.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  UserModel? _user;
  PatientModel? _patient;
  String? _token;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get user => _user;
  PatientModel? get patient => _patient;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _token != null;

  // Check stored credentials on launch
  Future<bool> tryAutoLogin() async {
    _isLoading = true;
    notifyListeners();
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final userStr = await _secureStorage.read(key: 'auth_user');
      final patientStr = await _secureStorage.read(key: 'auth_patient');

      if (userStr != null) {
        _user = UserModel.fromJson(jsonDecode(userStr));
      }
      if (patientStr != null) {
        _patient = PatientModel.fromJson(jsonDecode(patientStr));
      }

      _token = token;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Gagal memuat sesi: $e';
      notifyListeners();
      return false;
    }
  }

  // Authenticate user via API
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        ApiEndpoints.login,
        data: {
          'email': email,
          'password': password,
        },
      );

      final data = response.data;
      if (response.statusCode == 200 && data is Map<String, dynamic> && data['token'] != null) {
        _token = data['token'];
        _user = UserModel.fromJson(data['user'] ?? {});
        if (data['patient'] != null) {
          _patient = PatientModel.fromJson(data['patient']);
        }

        // Save session locally
        await _secureStorage.write(key: 'auth_token', value: _token);
        await _secureStorage.write(key: 'auth_user', value: jsonEncode(_user?.toJson()));
        if (_patient != null) {
          await _secureStorage.write(key: 'auth_patient', value: jsonEncode(_patient?.toJson()));
        }

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final message = data is Map ? data['message'] : null;
        _errorMessage = message ?? 'Login gagal, silakan periksa kredensial Anda.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // Register user via API
  Future<bool> register(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        ApiEndpoints.register,
        data: data,
      );

      final responseData = response.data;
      if (response.statusCode == 201 && responseData is Map<String, dynamic> && responseData['token'] != null) {
        _token = responseData['token'];
        _user = UserModel.fromJson(responseData['user'] ?? {});
        if (responseData['patient'] != null) {
          _patient = PatientModel.fromJson(responseData['patient']);
        }

        // Save session locally
        await _secureStorage.write(key: 'auth_token', value: _token);
        await _secureStorage.write(key: 'auth_user', value: jsonEncode(_user?.toJson()));
        if (_patient != null) {
          await _secureStorage.write(key: 'auth_patient', value: jsonEncode(_patient?.toJson()));
        }

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final message = responseData is Map ? responseData['message'] : null;
        _errorMessage = message ?? 'Registrasi gagal. Silakan periksa kembali data Anda.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _isLoading = false;
      _errorMessage = ApiService.errorMessage(e);
      notifyListeners();
      return false;
    }
  }

  // Revoke credentials and clear session
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Send logout request to backend
      if (_token != null) {
        await _apiService.post(ApiEndpoints.logout);
      }
    } catch (e) {
      // Print error but continue local logout anyway
      debugPrint('Logout API Error: $e');
    } finally {
      // Clear local cache
      _token = null;
      _user = null;
      _patient = null;
      await _secureStorage.delete(key: 'auth_token');
      await _secureStorage.delete(key: 'auth_user');
      await _secureStorage.delete(key: 'auth_patient');
      
      _isLoading = false;
      notifyListeners();
    }
  }

  // Register device token for FCM
  Future<void> registerDeviceToken(String fcmToken) async {
    try {
      await _apiService.post(
        ApiEndpoints.deviceToken,
        data: {'fcm_token': fcmToken},
      );
    } catch (e) {
      debugPrint('Register device token failed: $e');
    }
  }

  // Update Profile
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post(ApiEndpoints.updateProfile, data: data);
      if (response.data != null && response.data['status'] == 'success') {
        _user = UserModel.fromJson(response.data['user']);
        if (response.data['patient'] != null) {
          _patient = PatientModel.fromJson(response.data['patient']);
        }
        
        // Update local cache
        await _secureStorage.write(key: 'auth_user', value: jsonEncode(response.data['user']));
        if (response.data['patient'] != null) {
          await _secureStorage.write(key: 'auth_patient', value: jsonEncode(response.data['patient']));
        }
        
        _isLoading = false;
        notifyListeners();
        return true;
      }
      return false;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data != null) {
        _errorMessage = e.response?.data['message'] ?? 'Gagal memperbarui profil.';
        if (e.response?.data['errors'] != null) {
          final Map<String, dynamic> errors = e.response?.data['errors'];
          _errorMessage = errors.values.first[0]; // Ambil pesan error pertama
        }
      } else {
        _errorMessage = 'Terjadi kesalahan jaringan.';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan sistem.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Change Password
  Future<bool> changePassword(String oldPassword, String newPassword, String newPasswordConfirmation) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.post(ApiEndpoints.updatePassword, data: {
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPasswordConfirmation,
      });

      if (response.data != null && response.data['status'] == 'success') {
        _isLoading = false;
        notifyListeners();
        return true;
      }
      return false;
    } on DioException catch (e) {
      if (e.response != null && e.response?.data != null) {
        _errorMessage = e.response?.data['message'] ?? 'Gagal mengubah kata sandi.';
        if (e.response?.data['errors'] != null) {
          final Map<String, dynamic> errors = e.response?.data['errors'];
          _errorMessage = errors.values.first[0];
        }
      } else {
        _errorMessage = 'Terjadi kesalahan jaringan.';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan sistem.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
