import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:wisebite_app/models/user_profile.dart';
import 'package:wisebite_app/services/hmac_service.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal();

  static ApiService get instance => _instance;

  // Local backend URL (change for production)
  static const String baseUrl = 'http://10.0.2.2:8000/api';
  // For physical device: 'http://your-machine-ip:8000/api'
  // For web: 'http://localhost:8000/api'

  final HmacService _hmacService = HmacService.instance;
  final http.Client _httpClient = http.Client();

  /// Sign request with HMAC authentication
  Future<Map<String, String>> _getAuthHeaders({
    required String method,
    required String path,
    required String body,
  }) async {
    final signature = await _hmacService.signRequest(
      method: method,
      path: path,
      body: body,
    );

    return {
      'Content-Type': 'application/json',
      'X-Device-Signature': signature,
    };
  }

  /// Health check
  Future<Map<String, dynamic>> healthCheck() async {
    try {
      final response = await _httpClient.get(
        Uri.parse('$baseUrl/health'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw ApiException(
          message: 'Health check failed',
          statusCode: response.statusCode,
          details: response.body,
        );
      }
    } on http.ClientException catch (e) {
      throw ApiException(
        message: 'Network error: ${e.message}',
        statusCode: 0,
        details: 'Could not connect to backend at $baseUrl',
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Register device with backend
  Future<Map<String, dynamic>> registerDevice() async {
    try {
      final payload = await _hmacService.getRegistrationPayload();
      final body = jsonEncode(payload);

      final headers = await _getAuthHeaders(
        method: 'POST',
        path: '/device/register',
        body: body,
      );

      final response = await _httpClient.post(
        Uri.parse('$baseUrl/device/register'),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw ApiException(
          message: 'Device registration failed',
          statusCode: response.statusCode,
          details: response.body,
        );
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Analyze product image
  Future<Map<String, dynamic>> analyzeProduct({
    required String imageBase64,
    required UserProfile userContext,
  }) async {
    try {
      final body = jsonEncode({
        'image': imageBase64,
        'context': {
          'allergies': userContext.allergies,
          'dietary_preferences': userContext.dietaryPreferences,
          'medical_conditions': userContext.medicalConditions,
        }
      });

      final headers = await _getAuthHeaders(
        method: 'POST',
        path: '/analyze-product',
        body: body,
      );

      final response = await _httpClient.post(
        Uri.parse('$baseUrl/analyze-product'),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 400) {
        final error = jsonDecode(response.body);
        throw ApiException(
          message: error['error'] ?? 'Invalid image',
          statusCode: 400,
          details: error['details'],
        );
      } else {
        throw ApiException(
          message: 'Failed to analyze product',
          statusCode: response.statusCode,
          details: response.body,
        );
      }
    } on http.ClientException catch (e) {
      throw ApiException(
        message: 'Network error during product analysis',
        statusCode: 0,
        details: e.message,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Suggest recipes based on inventory
  Future<Map<String, dynamic>> suggestRecipes({
    required List<Map<String, dynamic>> inventory,
    required String mealType,
    required UserProfile userProfile,
    int? maxPrepTime,
  }) async {
    try {
      final body = jsonEncode({
        'inventory': inventory,
        'meal_type': mealType,
        'allergies': userProfile.allergies,
        'dietary_preferences': userProfile.dietaryPreferences,
        'medical_conditions': userProfile.medicalConditions,
        'max_prep_time': maxPrepTime ?? 60,
      });

      final headers = await _getAuthHeaders(
        method: 'POST',
        path: '/suggest-recipes',
        body: body,
      );

      final response = await _httpClient.post(
        Uri.parse('$baseUrl/suggest-recipes'),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 400) {
        final error = jsonDecode(response.body);
        throw ApiException(
          message: error['error'] ?? 'No recipes found',
          statusCode: 400,
          details: error['details'],
        );
      } else {
        throw ApiException(
          message: 'Failed to suggest recipes',
          statusCode: response.statusCode,
          details: response.body,
        );
      }
    } on http.ClientException catch (e) {
      throw ApiException(
        message: 'Network error during recipe suggestion',
        statusCode: 0,
        details: e.message,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Generate nudges
  Future<Map<String, dynamic>> generateNudges({
    required UserProfile userProfile,
    required List<Map<String, dynamic>> mealHistory,
    required String trigger,
  }) async {
    try {
      final body = jsonEncode({
        'user_profile': {
          'health_goals': userProfile.healthGoal,
          'allergies': userProfile.allergies,
          'dietary_preferences': userProfile.dietaryPreferences,
          'medical_conditions': userProfile.medicalConditions,
        },
        'meal_history': mealHistory,
        'trigger': trigger,
      });

      final headers = await _getAuthHeaders(
        method: 'POST',
        path: '/generate-nudges',
        body: body,
      );

      final response = await _httpClient.post(
        Uri.parse('$baseUrl/generate-nudges'),
        headers: headers,
        body: body,
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw ApiException(
          message: 'Failed to generate nudges',
          statusCode: response.statusCode,
          details: response.body,
        );
      }
    } on http.ClientException catch (e) {
      throw ApiException(
        message: 'Network error during nudge generation',
        statusCode: 0,
        details: e.message,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Close HTTP client
  void dispose() {
    _httpClient.close();
  }
}

/// Custom API exception
class ApiException implements Exception {
  final String message;
  final int statusCode;
  final String? details;

  ApiException({
    required this.message,
    required this.statusCode,
    this.details,
  });

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}
