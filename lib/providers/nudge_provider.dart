import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import 'package:wisebite_app/models/nudge.dart';
import 'package:wisebite_app/services/database_service.dart';

class NudgeProvider extends ChangeNotifier {
  List<Nudge> _nudges = [];
  bool _isLoading = false;

  List<Nudge> get nudges => _nudges;
  bool get isLoading => _isLoading;

  Future<void> loadNudges() async {
    _isLoading = true;
    notifyListeners();

    try {
      final db = await DatabaseService.instance.database;
      final result = await db.query(
        'nudges',
        where: 'expiresAt IS NULL OR expiresAt > ?',
        whereArgs: [DateTime.now().toIso8601String()],
        orderBy: 'createdAt DESC',
      );
      _nudges = result.map((e) => Nudge.fromMap(e)).toList();
    } catch (e) {
      debugPrint('Error loading nudges: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addNudge({
    required String text,
    required String type,
    required String priority,
    DateTime? expiresAt,
  }) async {
    try {
      final nudge = Nudge(
        id: const Uuid().v4(),
        text: text,
        type: type,
        priority: priority,
        createdAt: DateTime.now(),
        expiresAt: expiresAt,
      );

      final db = await DatabaseService.instance.database;
      await db.insert(
        'nudges',
        nudge.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      _nudges.insert(0, nudge);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding nudge: $e');
      rethrow;
    }
  }

  Future<void> deleteNudge(String nudgeId) async {
    try {
      final db = await DatabaseService.instance.database;
      await db.delete(
        'nudges',
        where: 'id = ?',
        whereArgs: [nudgeId],
      );

      _nudges.removeWhere((e) => e.id == nudgeId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting nudge: $e');
      rethrow;
    }
  }

  Future<void> generateAndAddNudges({
    required String trigger,
    required List<Map<String, dynamic>> mealHistory,
  }) async {
    try {
      // Call backend to generate nudges
      // This would be integrated with ApiService
      // For now, we'll add placeholder nudges based on trigger
      
      final nudgeTexts = _generateNudgeTexts(trigger);
      
      for (var text in nudgeTexts) {
        await addNudge(
          text: text,
          type: _getNudgeType(trigger),
          priority: 'medium',
          expiresAt: DateTime.now().add(const Duration(hours: 2)),
        );
      }
    } catch (e) {
      debugPrint('Error generating nudges: $e');
      rethrow;
    }
  }

  List<String> _generateNudgeTexts(String trigger) {
    switch (trigger) {
      case 'food_delivery_app':
        return [
          'Hey! Why not cook a healthier meal at home? 🍳',
          'We have some great recipes for you based on your inventory!',
          'Save money and calories - try cooking today!',
        ];
      case 'meal_time':
        return [
          'It\'s lunch time! Check out today\'s recipe suggestions.',
          'Don\'t forget to log your meal!',
          'Time for a healthy meal? Let\'s find something delicious.',
        ];
      case 'low_activity':
        return [
          'You haven\'t logged any meals today. How are you doing?',
          'Let\'s track your nutrition today!',
        ];
      default:
        return ['Keep up with your health goals! 💪'];
    }
  }

  String _getNudgeType(String trigger) {
    switch (trigger) {
      case 'food_delivery_app':
        return 'financial_motivation';
      case 'meal_time':
        return 'recipe_suggestion';
      case 'low_activity':
        return 'habit_reminder';
      default:
        return 'health_tip';
    }
  }

  List<Nudge> getNudgesByType(String type) {
    return _nudges.where((e) => e.type == type).toList();
  }

  List<Nudge> getNudgesByPriority(String priority) {
    return _nudges.where((e) => e.priority == priority).toList();
  }
}
