import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:wisebite_app/models/user_profile.dart';
import 'package:wisebite_app/services/database_service.dart';
import 'package:sqflite/sqflite.dart';

class UserProvider extends ChangeNotifier {
  UserProfile? _userProfile;
  bool _onboardingCompleted = false;

  UserProfile? get userProfile => _userProfile;
  bool get onboardingCompleted => _onboardingCompleted;

  Future<bool> hasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    _onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;
    
    if (_onboardingCompleted) {
      await loadUserProfile();
    }
    
    return _onboardingCompleted;
  }

  Future<void> loadUserProfile() async {
    try {
      final db = await DatabaseService.instance.database;
      final result = await db.query('user_profile');
      
      if (result.isNotEmpty) {
        _userProfile = UserProfile.fromMap(result.first);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
  }

  Future<void> saveUserProfile({
    required String healthGoal,
    required List<String> dietaryPreferences,
    required List<String> allergies,
    required List<String> medicalConditions,
    int? dailyCalorieTarget,
    String? name,
  }) async {
    try {
      final userId = const Uuid().v4();
      final now = DateTime.now();
      
      _userProfile = UserProfile(
        id: userId,
        name: name,
        healthGoal: healthGoal,
        dietaryPreferences: dietaryPreferences,
        allergies: allergies,
        medicalConditions: medicalConditions,
        dailyCalorieTarget: dailyCalorieTarget,
        createdAt: now,
        updatedAt: now,
      );

      final db = await DatabaseService.instance.database;
      
      // Delete existing profile if any
      await db.delete('user_profile');
      
      // Insert new profile
      await db.insert(
        'user_profile',
        _userProfile!.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Mark onboarding as completed
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_completed', true);
      _onboardingCompleted = true;

      notifyListeners();
    } catch (e) {
      debugPrint('Error saving user profile: $e');
      rethrow;
    }
  }

  Future<void> updateUserProfile({
    String? healthGoal,
    List<String>? dietaryPreferences,
    List<String>? allergies,
    List<String>? medicalConditions,
    int? dailyCalorieTarget,
    String? name,
  }) async {
    try {
      if (_userProfile == null) return;

      _userProfile = _userProfile!.copyWith(
        healthGoal: healthGoal,
        dietaryPreferences: dietaryPreferences,
        allergies: allergies,
        medicalConditions: medicalConditions,
        dailyCalorieTarget: dailyCalorieTarget,
        name: name,
        updatedAt: DateTime.now(),
      );

      final db = await DatabaseService.instance.database;
      await db.update(
        'user_profile',
        _userProfile!.toMap(),
        where: 'id = ?',
        whereArgs: [_userProfile!.id],
      );

      notifyListeners();
    } catch (e) {
      debugPrint('Error updating user profile: $e');
      rethrow;
    }
  }

  Future<void> clearUserData() async {
    try {
      final db = await DatabaseService.instance.database;
      await db.delete('user_profile');
      await db.delete('ingredients');
      await db.delete('meals');
      await db.delete('recipes');
      await db.delete('nudges');

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _userProfile = null;
      _onboardingCompleted = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing user data: $e');
      rethrow;
    }
  }
}
