class Task {
  final String id;
  String title;
  String category;
  bool isCompleted;
  int pomodorosCompleted;
  final DateTime createdAt;
  DateTime? completedAt;

  Task({
    required this.id,
    required this.title,
    this.category = 'General',
    this.isCompleted = false,
    this.pomodorosCompleted = 0,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'isCompleted': isCompleted,
        'pomodorosCompleted': pomodorosCompleted,
        'createdAt': createdAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String? ?? 'General',
        isCompleted: json['isCompleted'] as bool? ?? false,
        pomodorosCompleted: json['pomodorosCompleted'] as int? ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String),
        completedAt: json['completedAt'] != null
            ? DateTime.parse(json['completedAt'] as String)
            : null,
      );
}
