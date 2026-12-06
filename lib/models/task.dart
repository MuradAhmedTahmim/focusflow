class Task {
  final String id;
  String title;
  String category;
  bool isCompleted;
  int pomodorosCompleted;
  final DateTime createdAt;
  DateTime? completedAt;

  /// Last time any field changed. Cloud sync uses it to pick the newer copy
  /// when the same task was edited on two devices.
  DateTime updatedAt;

  Task({
    required this.id,
    required this.title,
    this.category = 'General',
    this.isCompleted = false,
    this.pomodorosCompleted = 0,
    DateTime? createdAt,
    this.completedAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? completedAt ?? createdAt ?? DateTime.now();

  /// Marks the task as changed now.
  void touch() => updatedAt = DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'isCompleted': isCompleted,
        'pomodorosCompleted': pomodorosCompleted,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final completedAt = json['completedAt'] != null
        ? DateTime.parse(json['completedAt'] as String)
        : null;
    // Tasks saved before updatedAt existed fall back to their last known
    // change.
    final updatedAt = json['updatedAt'] != null
        ? DateTime.parse(json['updatedAt'] as String)
        : (completedAt ?? createdAt);
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String? ?? 'General',
      isCompleted: json['isCompleted'] as bool? ?? false,
      pomodorosCompleted: json['pomodorosCompleted'] as int? ?? 0,
      createdAt: createdAt,
      completedAt: completedAt,
      updatedAt: updatedAt,
    );
  }
}
