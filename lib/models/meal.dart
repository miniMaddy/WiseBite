class Meal {
  final String id;
  final String name;
  final String mealType; // breakfast, lunch, dinner, snack
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final DateTime loggedAt;
  final String? recipeId;
  final String? notes;

  Meal({
    required this.id,
    required this.name,
    required this.mealType,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.loggedAt,
    this.recipeId,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'mealType': mealType,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'loggedAt': loggedAt.toIso8601String(),
      'recipeId': recipeId,
      'notes': notes,
    };
  }

  factory Meal.fromMap(Map<String, dynamic> map) {
    return Meal(
      id: map['id'] as String,
      name: map['name'] as String,
      mealType: map['mealType'] as String,
      calories: (map['calories'] as num).toDouble(),
      protein: (map['protein'] as num).toDouble(),
      carbs: (map['carbs'] as num).toDouble(),
      fat: (map['fat'] as num).toDouble(),
      loggedAt: DateTime.parse(map['loggedAt'] as String),
      recipeId: map['recipeId'] as String?,
      notes: map['notes'] as String?,
    );
  }

  Meal copyWith({
    String? id,
    String? name,
    String? mealType,
    double? calories,
    double? protein,
    double? carbs,
    double? fat,
    DateTime? loggedAt,
    String? recipeId,
    String? notes,
  }) {
    return Meal(
      id: id ?? this.id,
      name: name ?? this.name,
      mealType: mealType ?? this.mealType,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      loggedAt: loggedAt ?? this.loggedAt,
      recipeId: recipeId ?? this.recipeId,
      notes: notes ?? this.notes,
    );
  }
}
