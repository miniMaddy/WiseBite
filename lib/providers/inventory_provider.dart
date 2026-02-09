import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:wisebite_app/models/ingredient.dart';
import 'package:wisebite_app/services/database_service.dart';

class InventoryProvider extends ChangeNotifier {
  List<Ingredient> _ingredients = [];
  bool _isLoading = false;

  List<Ingredient> get ingredients => _ingredients;
  bool get isLoading => _isLoading;

  List<Ingredient> get ingredientsByCategory {
    final Map<String, List<Ingredient>> grouped = {};
    for (var ingredient in _ingredients) {
      if (!grouped.containsKey(ingredient.category)) {
        grouped[ingredient.category] = [];
      }
      grouped[ingredient.category]!.add(ingredient);
    }
    return grouped.values.expand((e) => e).toList();
  }

  Future<void> loadIngredients() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseService.instance.database;
      final result = await db.query('ingredients');
      _ingredients = result.map((e) => Ingredient.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading ingredients: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addIngredient({
    required String name,
    required String category,
    required double quantity,
    required String unit,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    DateTime? expiresAt,
  }) async {
    try {
      final ingredient = Ingredient(
        id: const Uuid().v4(),
        name: name,
        category: category,
        quantity: quantity,
        unit: unit,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        addedAt: DateTime.now(),
        expiresAt: expiresAt ?? DateTime.now().add(const Duration(days: 7)),
      );

      final db = await DatabaseService.instance.database;
      await db.insert(
        'ingredients',
        ingredient.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _ingredients.add(ingredient);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding ingredient: $e');
      rethrow;
    }
  }

  Future<void> addMultipleIngredients(List<Ingredient> ingredients) async {
    try {
      final db = await DatabaseService.instance.database;
      
      for (var ingredient in ingredients) {
        await db.insert(
          'ingredients',
          ingredient.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      _ingredients.addAll(ingredients);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding multiple ingredients: $e');
      rethrow;
    }
  }

  Future<void> deleteIngredient(String ingredientId) async {
    try {
      final db = await DatabaseService.instance.database;
      await db.delete(
        'ingredients',
        where: 'id = ?',
        whereArgs: [ingredientId],
      );

      _ingredients.removeWhere((e) => e.id == ingredientId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting ingredient: $e');
      rethrow;
    }
  }

  Future<void> updateIngredient(Ingredient ingredient) async {
    try {
      final db = await DatabaseService.instance.database;
      await db.update(
        'ingredients',
        ingredient.toMap(),
        where: 'id = ?',
        whereArgs: [ingredient.id],
      );

      final index = _ingredients.indexWhere((e) => e.id == ingredient.id);
      if (index != -1) {
        _ingredients[index] = ingredient;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating ingredient: $e');
      rethrow;
    }
  }

  List<Ingredient> searchIngredients(String query) {
    if (query.isEmpty) return _ingredients;
    return _ingredients
        .where((e) => e.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  List<Map<String, dynamic>> getInventoryForApi() {
    return _ingredients
        .map((e) => {
              'name': e.name,
              'quantity': e.quantity,
              'unit': e.unit,
            })
        .toList();
  }
}
