class Nudge {
  final String id;
  final String text;
  final String type; // financial_motivation, recipe_suggestion, health_tip, habit_reminder
  final String priority; // high, medium, low
  final DateTime createdAt;
  final DateTime? expiresAt;

  Nudge({
    required this.id,
    required this.text,
    required this.type,
    required this.priority,
    required this.createdAt,
    this.expiresAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'type': type,
      'priority': priority,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
    };
  }

  factory Nudge.fromMap(Map<String, dynamic> map) {
    return Nudge(
      id: map['id'] as String,
      text: map['text'] as String,
      type: map['type'] as String,
      priority: map['priority'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      expiresAt: map['expiresAt'] != null ? DateTime.parse(map['expiresAt'] as String) : null,
    );
  }
}
