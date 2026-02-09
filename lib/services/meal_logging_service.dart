import 'package:flutter/material.dart';
import 'package:wisebite_app/models/user_profile.dart';
import 'package:wisebite_app/services/api_service.dart';
import 'package:wisebite_app/services/notification_service.dart';

class MealLoggingService {
  static final MealLoggingService _instance = MealLoggingService._internal();

  factory MealLoggingService() {
    return _instance;
  }

  MealLoggingService._internal();

  static MealLoggingService get instance => _instance;

  final ApiService _apiService = ApiService.instance;
  final NotificationService _notificationService = NotificationService.instance;

  /// Log meal and generate nudges
  Future<void> logMealAndGenerateNudges({
    required String mealName,
    required String mealType,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    required UserProfile userProfile,
    required List<Map<String, dynamic>> recentMealHistory,
  }) async {
    try {
      // Prepare meal history for nudge generation
      final mealHistory = [
        ...recentMealHistory,
        {
          'meal': mealType,
          'name': mealName,
          'calories': calories,
          'protein': protein,
          'carbs': carbs,
          'fat': fat,
          'timestamp': DateTime.now().toIso8601String(),
        }
      ];

      // Generate nudges based on meal logging
      final nudgesResponse = await _apiService.generateNudges(
        userProfile: userProfile,
        mealHistory: mealHistory,
        trigger: 'manual', // User manually logged meal
      );

      final nudges = nudgesResponse['nudges'] as List<dynamic>? ?? [];

      // Show nudge notifications if any
      for (var nudge in nudges) {
        final nudgeText = nudge['text'] ?? 'Keep up your healthy eating!';
        final nudgeType = nudge['type'] ?? 'health_reminder';
        final priority = nudge['priority'] ?? 'medium';

        // Show notification based on priority
        if (priority == 'high') {
          await _notificationService.showNotification(
            title: 'WiseBite Nudge',
            body: nudgeText,
            payload: 'nudge_${nudge['id']}',
          );
        }

        debugPrint('Nudge ($nudgeType): $nudgeText');
      }
    } on ApiException catch (e) {
      debugPrint('Error generating nudges: ${e.message}');
      // Don't throw - nudge generation failure shouldn't prevent meal logging
    } catch (e) {
      debugPrint('Error in meal logging service: $e');
    }
  }

  /// Get nudges for specific trigger
  Future<List<Map<String, dynamic>>> getNudges({
    required UserProfile userProfile,
    required List<Map<String, dynamic>> mealHistory,
    required String trigger,
  }) async {
    try {
      final response = await _apiService.generateNudges(
        userProfile: userProfile,
        mealHistory: mealHistory,
        trigger: trigger,
      );

      final nudges = response['nudges'] as List<dynamic>? ?? [];
      return nudges.cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint('Error getting nudges: $e');
      return [];
    }
  }
}
