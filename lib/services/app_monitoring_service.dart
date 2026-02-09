import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:wisebite_app/models/user_profile.dart';
import 'package:wisebite_app/services/api_service.dart';
import 'package:wisebite_app/services/notification_service.dart';

class AppMonitoringService {
  static final AppMonitoringService _instance = AppMonitoringService._internal();

  factory AppMonitoringService() {
    return _instance;
  }

  AppMonitoringService._internal();

  static AppMonitoringService get instance => _instance;

  static const platform = MethodChannel('com.wisebite.app/app_monitoring');

  final ApiService _apiService = ApiService.instance;
  final NotificationService _notificationService = NotificationService.instance;

  Timer? _monitoringTimer;
  String? _lastDetectedApp;
  DateTime? _lastNudgeTime;

  // Food delivery apps to monitor
  static const List<String> foodDeliveryApps = [
    'com.ubereats',
    'com.swiggy.android',
    'com.zomato',
    'com.doordash.android',
    'com.grubhub.android',
    'com.deliveroo.android',
    'com.foodpanda.android',
  ];

  // Meal times (in 24-hour format)
  static const Map<String, String> mealTimes = {
    'breakfast': '07:00-09:00',
    'lunch': '12:00-14:00',
    'dinner': '19:00-21:00',
  };

  /// Start monitoring app usage
  Future<void> startMonitoring() async {
    if (_monitoringTimer != null) {
      debugPrint('App monitoring already running');
      return;
    }

    debugPrint('Starting app usage monitoring');

    // Check every 30 seconds
    _monitoringTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _checkForegroundApp();
    });

    // Also check meal times every minute
    Timer.periodic(const Duration(minutes: 1), (_) async {
      await _checkMealTime();
    });
  }

  /// Stop monitoring app usage
  Future<void> stopMonitoring() async {
    _monitoringTimer?.cancel();
    _monitoringTimer = null;
    debugPrint('App usage monitoring stopped');
  }

  /// Check if food delivery app is in foreground
  Future<void> _checkForegroundApp() async {
    try {
      final foregroundApp = await platform.invokeMethod<String>('getForegroundApp');

      if (foregroundApp == null) {
        return;
      }

      debugPrint('Foreground app: $foregroundApp');

      // Check if it's a food delivery app
      final isFoodApp = foodDeliveryApps.any((app) => foregroundApp.contains(app));

      if (isFoodApp && _lastDetectedApp != foregroundApp) {
        _lastDetectedApp = foregroundApp;
        debugPrint('Food delivery app detected: $foregroundApp');

        // Trigger nudge generation
        await _generateFoodAppNudge(foregroundApp);
      } else if (!isFoodApp) {
        _lastDetectedApp = null;
      }
    } on PlatformException catch (e) {
      debugPrint('Error checking foreground app: ${e.message}');
    } catch (e) {
      debugPrint('Error in app monitoring: $e');
    }
  }

  /// Generate nudge when food app is detected
  Future<void> _generateFoodAppNudge(String appName) async {
    try {
      // Throttle nudges - only show once per 2 hours
      if (_lastNudgeTime != null &&
          DateTime.now().difference(_lastNudgeTime!).inHours < 2) {
        debugPrint('Nudge throttled - shown recently');
        return;
      }

      // This would be called with user profile and meal history
      // For now, just log the detection
      debugPrint('Would generate nudge for food app: $appName');

      _lastNudgeTime = DateTime.now();
    } catch (e) {
      debugPrint('Error generating food app nudge: $e');
    }
  }

  /// Check if current time is a meal time and generate nudge
  Future<void> _checkMealTime() async {
    try {
      final now = DateTime.now();
      final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      for (final entry in mealTimes.entries) {
        final mealType = entry.key;
        final timeRange = entry.value;
        final times = timeRange.split('-');
        final startTime = times[0];
        final endTime = times[1];

        // Check if current time is within meal time window
        if (currentTime.compareTo(startTime) >= 0 && currentTime.compareTo(endTime) < 0) {
          // Check if we haven't shown a nudge for this meal today
          final key = 'meal_nudge_$mealType';

          // Generate nudge for meal time
          await _generateMealTimeNudge(mealType);
          break;
        }
      }
    } catch (e) {
      debugPrint('Error checking meal time: $e');
    }
  }

  /// Generate nudge for meal time
  Future<void> _generateMealTimeNudge(String mealType) async {
    try {
      debugPrint('Meal time nudge for: $mealType');

      // Show notification for meal time
      await _notificationService.showNotification(
        title: 'Meal Time!',
        body: 'Time for $mealType. Check out some healthy recipes!',
        payload: 'meal_time_$mealType',
      );
    } catch (e) {
      debugPrint('Error generating meal time nudge: $e');
    }
  }

  /// Get foreground app (for testing)
  Future<String?> getForegroundApp() async {
    try {
      final app = await platform.invokeMethod<String>('getForegroundApp');
      return app;
    } on PlatformException catch (e) {
      debugPrint('Error: ${e.message}');
      return null;
    }
  }

  /// Check if app has usage stats permission
  Future<bool> hasUsageStatsPermission() async {
    try {
      final hasPermission = await platform.invokeMethod<bool>('hasUsageStatsPermission');
      return hasPermission ?? false;
    } on PlatformException catch (e) {
      debugPrint('Error checking permission: ${e.message}');
      return false;
    }
  }

  /// Request usage stats permission
  Future<void> requestUsageStatsPermission() async {
    try {
      await platform.invokeMethod('requestUsageStatsPermission');
    } on PlatformException catch (e) {
      debugPrint('Error requesting permission: ${e.message}');
    }
  }
}
