import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:wisebite_app/models/recipe.dart';
import 'package:wisebite_app/services/database_service.dart';

class RecipeProvider extends ChangeNotifier {
  List<Recipe> _recipes = [];
  List<Recipe> _suggestedRecipes = [];
  bool _isLoading = false;

  List<Recipe> get recipes => _recipes;
  List<Recipe> get suggestedRecipes => _suggestedRecipes;
  bool get isLoading => _isLoading;

  Future<void> loadRecipes() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseService.instance.database;
      final result = await db.query('recipes');
      _recipes = result.map((e) => Recipe.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading recipes: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setSuggestedRecipes(List<Recipe> recipes) async {
    _suggestedRecipes = recipes;
    notifyListeners();
  }

  Future<void> addRecipe(Recipe recipe) async {
    try {
      final db = await DatabaseService.instance.database;
      await db.insert(
        'recipes',
        recipe.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _recipes.add(recipe);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding recipe: $e');
      rethrow;
    }
  }

  Future<void> deleteRecipe(String recipeId) async {
    try {
      final db = await DatabaseService.instance.database;
      await db.delete(
        'recipes',
        where: 'id = ?',
        whereArgs: [recipeId],
      );

      _recipes.removeWhere((e) => e.id == recipeId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting recipe: $e');
      rethrow;
    }
  }

  List<Recipe> filterByMealType(String mealType) {
    return _suggestedRecipes.where((e) => e.mealType == mealType).toList();
  }

  List<Recipe> filterByPrepTime(int maxMinutes) {
    return _suggestedRecipes.where((e) => e.prepTimeMinutes <= maxMinutes).toList();
  }

  Recipe? getRecipeById(String recipeId) {
    try {
      return _recipes.firstWhere((e) => e.id == recipeId);
    } catch (e) {
      return null;
    }
  }
}
