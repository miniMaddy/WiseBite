class Recipe {
  final String id;
  final String name;
  final String? description;
  final int prepTimeMinutes;
  final int servings;
  final double totalCalories;
  final double protein;
  final double carbs;
  final double fat;
  final String? imageUrl;
  final List<RecipeIngredient> ingredients;
  final List<String> instructions;
  final String mealType; // breakfast, lunch, dinner, snack
  final String? youtubeSearchQuery;
  final DateTime createdAt;

  Recipe({
    required this.id,
    required this.name,
    this.description,
    required this.prepTimeMinutes,
    required this.servings,
    required this.totalCalories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.imageUrl,
    required this.ingredients,
    required this.instructions,
    required this.mealType,
    this.youtubeSearchQuery,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'prepTimeMinutes': prepTimeMinutes,
      'servings': servings,
      'totalCalories': totalCalories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'imageUrl': imageUrl,
      'ingredients': ingredients.map((e) => e.toMap()).toList(),
      'instructions': instructions.join('|||'),
      'mealType': mealType,
      'youtubeSearchQuery': youtubeSearchQuery,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Recipe.fromMap(Map<String, dynamic> map) {
    return Recipe(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      prepTimeMinutes: map['prepTimeMinutes'] as int,
      servings: map['servings'] as int,
      totalCalories: (map['totalCalories'] as num).toDouble(),
      protein: (map['protein'] as num).toDouble(),
      carbs: (map['carbs'] as num).toDouble(),
      fat: (map['fat'] as num).toDouble(),
      imageUrl: map['imageUrl'] as String?,
      ingredients: (map['ingredients'] as List?)?.map((e) => RecipeIngredient.fromMap(e as Map<String, dynamic>)).toList() ?? [],
      instructions: (map['instructions'] as String).split('|||').where((e) => e.isNotEmpty).toList(),
      mealType: map['mealType'] as String,
      youtubeSearchQuery: map['youtubeSearchQuery'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

class RecipeIngredient {
  final String name;
  final double quantity;
  final String unit;

  RecipeIngredient({
    required this.name,
    required this.quantity,
    required this.unit,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'unit': unit,
    };
  }

  factory RecipeIngredient.fromMap(Map<String, dynamic> map) {
    return RecipeIngredient(
      name: map['name'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      unit: map['unit'] as String,
    );
  }
}
