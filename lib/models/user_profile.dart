class UserProfile {
  final String id;
  final String? name;
  final String healthGoal; // weight_loss, muscle_gain, maintain, general_health
  final List<String> dietaryPreferences; // vegetarian, vegan, keto, low_carb, gluten_free
  final List<String> allergies;
  final List<String> medicalConditions; // diabetes, hypertension, high_cholesterol, etc.
  final int? dailyCalorieTarget;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    this.name,
    required this.healthGoal,
    required this.dietaryPreferences,
    required this.allergies,
    required this.medicalConditions,
    this.dailyCalorieTarget,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'healthGoal': healthGoal,
      'dietaryPreferences': dietaryPreferences.join(','),
      'allergies': allergies.join(','),
      'medicalConditions': medicalConditions.join(','),
      'dailyCalorieTarget': dailyCalorieTarget,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      name: map['name'] as String?,
      healthGoal: map['healthGoal'] as String,
      dietaryPreferences: (map['dietaryPreferences'] as String).split(',').where((e) => e.isNotEmpty).toList(),
      allergies: (map['allergies'] as String).split(',').where((e) => e.isNotEmpty).toList(),
      medicalConditions: (map['medicalConditions'] as String).split(',').where((e) => e.isNotEmpty).toList(),
      dailyCalorieTarget: map['dailyCalorieTarget'] as int?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? healthGoal,
    List<String>? dietaryPreferences,
    List<String>? allergies,
    List<String>? medicalConditions,
    int? dailyCalorieTarget,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      healthGoal: healthGoal ?? this.healthGoal,
      dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
      allergies: allergies ?? this.allergies,
      medicalConditions: medicalConditions ?? this.medicalConditions,
      dailyCalorieTarget: dailyCalorieTarget ?? this.dailyCalorieTarget,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
