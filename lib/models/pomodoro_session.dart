enum SessionType { work, shortBreak, longBreak }

class PomodoroSession {
  final String id;
  final SessionType type;
  final int durationSeconds;
  final DateTime startedAt;
  final DateTime completedAt;
  final String? taskId;

  PomodoroSession({
    required this.id,
    required this.type,
    required this.durationSeconds,
    required this.startedAt,
    required this.completedAt,
    this.taskId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.index,
      'durationSeconds': durationSeconds,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt.toIso8601String(),
      'taskId': taskId,
    };
  }

  factory PomodoroSession.fromJson(Map<String, dynamic> json) {
    return PomodoroSession(
      id: json['id'] as String,
      type: SessionType.values[json['type'] as int],
      durationSeconds: json['durationSeconds'] as int,
      startedAt: DateTime.parse(json['startedAt'] as String),
      completedAt: DateTime.parse(json['completedAt'] as String),
      taskId: json['taskId'] as String?,
    );
  }
}
