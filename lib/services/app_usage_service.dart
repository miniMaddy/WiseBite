import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'dart:async';

class AppUsageService {
  static final AppUsageService _instance = AppUsageService._internal();

  factory AppUsageService() {
    return _instance;
  }

  AppUsageService._internal();

  static AppUsageService get instance => _instance;

  // List of food delivery app package names
  static const List<String> foodDeliveryApps = [
    'com.ubereats',
    'com.swiggy.android',
    'com.zomato',
    'com.doordash.consumer',
    'com.grubhub.android',
    'com.deliveroo.android',
    'com.justeat.app',
    'com.foodpanda.android',
  ];

  // List of social media and entertainment apps (for context)
  static const List<String> contextApps = [
    'com.instagram.android',
    'com.facebook.katana',
    'com.twitter.android',
    'com.snapchat.android',
    'com.tiktok.android',
    'com.netflix.mediaclient',
    'com.spotify.music',
  ];

  /// Get currently active app package name
  /// Note: This requires PACKAGE_USAGE_STATS permission
  Future<String?> getCurrentActiveApp() async {
    try {
      // This is a simplified version - actual implementation would use
      // UsageStatsManager via platform channel
      // For now, we'll return null as placeholder
      return null;
    } catch (e) {
      print('Error getting active app: $e');
      return null;
    }
  }

  /// Check if a food delivery app is currently active
  Future<bool> isFoodDeliveryAppActive() async {
    try {
      final activeApp = await getCurrentActiveApp();
      if (activeApp == null) return false;
      
      return foodDeliveryApps.contains(activeApp);
    } catch (e) {
      print('Error checking food delivery app: $e');
      return false;
    }
  }

  /// Monitor app usage in background
  /// This would typically be called from a background service
  Future<void> startMonitoring(
    Function(String appPackage) onFoodDeliveryAppDetected,
  ) async {
    try {
      // This would be implemented with a background service
      // For now, this is a placeholder
      print('App usage monitoring started');
    } catch (e) {
      print('Error starting app monitoring: $e');
    }
  }

  /// Stop monitoring
  Future<void> stopMonitoring() async {
    try {
      print('App usage monitoring stopped');
    } catch (e) {
      print('Error stopping app monitoring: $e');
    }
  }

  /// Get app label/name from package
  Future<String?> getAppLabel(String packageName) async {
    try {
      // This would require PackageManager access
      // For now, return a readable name
      final appNames = {
        'com.ubereats': 'Uber Eats',
        'com.swiggy.android': 'Swiggy',
        'com.zomato': 'Zomato',
        'com.doordash.consumer': 'DoorDash',
        'com.grubhub.android': 'Grubhub',
        'com.deliveroo.android': 'Deliveroo',
        'com.justeat.app': 'Just Eat',
        'com.foodpanda.android': 'Food Panda',
      };
      
      return appNames[packageName] ?? packageName;
    } catch (e) {
      print('Error getting app label: $e');
      return null;
    }
  }

  /// Check if app has required permissions
  Future<bool> hasRequiredPermissions() async {
    try {
      // Check for PACKAGE_USAGE_STATS permission
      // This would be implemented with proper permission checking
      return true;
    } catch (e) {
      print('Error checking permissions: $e');
      return false;
    }
  }

  /// Request required permissions
  Future<bool> requestPermissions() async {
    try {
      // Request PACKAGE_USAGE_STATS permission
      // This would be implemented with proper permission handling
      return true;
    } catch (e) {
      print('Error requesting permissions: $e');
      return false;
    }
  }
}
