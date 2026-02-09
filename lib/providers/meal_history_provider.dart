import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:wisebite_app/models/meal.dart';
import 'package:wisebite_app/services/database_service.dart';

class MealHistoryProvider extends ChangeNotifier {
  List<Meal> _meals = [];
  bool _isLoading = false;

  List<Meal> get meals => _meals;
  bool get isLoading => _isLoading;

  Future<void> loadMeals() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseService.instance.database;
      final result = await db.query('meals', orderBy: 'loggedAt DESC');
      _meals = result.map((e) => Meal.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading meals: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addMeal({
    required String name,
    required String mealType,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    String? recipeId,
    String? notes,
  }) async {
    try {
      final meal = Meal(
        id: const Uuid().v4(),
        name: name,
        mealType: mealType,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        loggedAt: DateTime.now(),
        recipeId: recipeId,
        notes: notes,
      );

      final db = await DatabaseService.instance.database;
      await db.insert(
        'meals',
        meal.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _meals.insert(0, meal);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding meal: $e');
      rethrow;
    }
  }

  Future<void> deleteMeal(String mealId) async {
    try {
      final db = await DatabaseService.instance.database;
      await db.delete(
        'meals',
        where: 'id = ?',
        whereArgs: [mealId],
      );

      _meals.removeWhere((e) => e.id == mealId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting meal: $e');
      rethrow;
    }
  }

  List<Meal> getMealsByDate(DateTime date) {
    return _meals.where((e) {
      return e.loggedAt.year == date.year &&
          e.loggedAt.month == date.month &&
          e.loggedAt.day == date.day;
    }).toList();
  }

  Map<String, dynamic> getDailySummary(DateTime date) {
    final dailyMeals = getMealsByDate(date);
    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (var meal in dailyMeals) {
      totalCalories += meal.calories;
      totalProtein += meal.protein;
      totalCarbs += meal.carbs;
      totalFat += meal.fat;
    }

    return {
      'calories': totalCalories,
      'protein': totalProtein,
      'carbs': totalCarbs,
      'fat': totalFat,
      'mealCount': dailyMeals.length,
    };
  }

  List<Meal> getTodaysMeals() {
    return getMealsByDate(DateTime.now());
  }

  List<Map<String, dynamic>> getMealHistoryForApi() {
    return _meals
        .map((e) => {
              'meal': e.name,
              'date': e.loggedAt.toIso8601String().split('T')[0],
              'calories': e.calories,
            })
        .toList();
  }
}
