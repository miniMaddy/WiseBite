import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wisebite_app/services/api_service.dart';
import 'package:wisebite_app/services/hmac_service.dart';

class DeviceProvider extends ChangeNotifier {
  bool _isRegistered = false;
  bool _isLoading = false;
  String? _error;

  bool get isRegistered => _isRegistered;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final ApiService _apiService = ApiService.instance;
  final HmacService _hmacService = HmacService.instance;

  /// Check if device is already registered
  Future<void> checkRegistration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isRegistered = prefs.getBool('device_registered') ?? false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error checking registration: $e');
    }
  }

  /// Register device with backend
  Future<bool> registerDevice() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Get device credentials
      final deviceId = await _hmacService.getDeviceId();
      final deviceSecret = await _hmacService.getDeviceSecret();

      debugPrint('Registering device: $deviceId');

      // Call backend to register
      final response = await _apiService.registerDevice();

      if (response['success'] == true) {
        // Mark as registered
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('device_registered', true);

        _isRegistered = true;
        _error = null;
        notifyListeners();

        debugPrint('Device registered successfully');
        return true;
      } else {
        _error = response['message'] ?? 'Registration failed';
        notifyListeners();
        return false;
      }
    } on ApiException catch (e) {
      _error = e.message;
      debugPrint('API Error during registration: $e');
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Unexpected error: $e';
      debugPrint('Error during registration: $e');
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Unregister device (clear credentials)
  Future<void> unregisterDevice() async {
    try {
      await _hmacService.clearCredentials();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('device_registered', false);

      _isRegistered = false;
      _error = null;
      notifyListeners();

      debugPrint('Device unregistered');
    } catch (e) {
      debugPrint('Error unregistering device: $e');
    }
  }

  /// Get device ID for debugging
  Future<String> getDeviceId() async {
    return await _hmacService.getDeviceId();
  }
}
