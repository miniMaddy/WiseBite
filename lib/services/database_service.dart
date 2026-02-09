import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  static DatabaseService get instance => _instance;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'wisebite.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // User Profile table
    await db.execute('''
      CREATE TABLE user_profile (
        id TEXT PRIMARY KEY,
        name TEXT,
        healthGoal TEXT NOT NULL,
        dietaryPreferences TEXT NOT NULL,
        allergies TEXT NOT NULL,
        medicalConditions TEXT NOT NULL,
        dailyCalorieTarget INTEGER,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Inventory table
    await db.execute('''
      CREATE TABLE ingredients (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        calories REAL NOT NULL,
        protein REAL NOT NULL,
        carbs REAL NOT NULL,
        fat REAL NOT NULL,
        addedAt TEXT NOT NULL,
        expiresAt TEXT NOT NULL
      )
    ''');

    // Recipes table
    await db.execute('''
      CREATE TABLE recipes (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        prepTimeMinutes INTEGER NOT NULL,
        servings INTEGER NOT NULL,
        totalCalories REAL NOT NULL,
        protein REAL NOT NULL,
        carbs REAL NOT NULL,
        fat REAL NOT NULL,
        imageUrl TEXT,
        ingredients TEXT NOT NULL,
        instructions TEXT NOT NULL,
        mealType TEXT NOT NULL,
        youtubeSearchQuery TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // Meal History table
    await db.execute('''
      CREATE TABLE meals (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        mealType TEXT NOT NULL,
        calories REAL NOT NULL,
        protein REAL NOT NULL,
        carbs REAL NOT NULL,
        fat REAL NOT NULL,
        loggedAt TEXT NOT NULL,
        recipeId TEXT,
        notes TEXT
      )
    ''');

    // Nudges table
    await db.execute('''
      CREATE TABLE nudges (
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
        type TEXT NOT NULL,
        priority TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        expiresAt TEXT
      )
    ''');

    // Create indexes for better query performance
    await db.execute('CREATE INDEX idx_ingredients_category ON ingredients(category)');
    await db.execute('CREATE INDEX idx_meals_loggedAt ON meals(loggedAt)');
    await db.execute('CREATE INDEX idx_recipes_mealType ON recipes(mealType)');
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
    }
  }
}
