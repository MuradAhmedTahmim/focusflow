import 'package:hive_flutter/hive_flutter.dart';
import '../models/task.dart';
import '../models/pomodoro_session.dart';

class LocalStorageService {
  static const String _tasksBoxName = 'tasks';
  static const String _settingsBoxName = 'settings';
  static const String _sessionsBoxName = 'sessions';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(_tasksBoxName);
    await Hive.openBox(_settingsBoxName);
    await Hive.openBox<Map>(_sessionsBoxName);
  }

  Box<Map> get _tasksBox => Hive.box<Map>(_tasksBoxName);
  Box get _settingsBox => Hive.box(_settingsBoxName);
  Box<Map> get _sessionsBox => Hive.box<Map>(_sessionsBoxName);

  // Tasks
  List<Task> getAllTasks() {
    return _tasksBox.values
        .map((map) => Task.fromJson(Map<String, dynamic>.from(map)))
        .toList();
  }

  Future<void> saveTask(Task task) async {
    await _tasksBox.put(task.id, task.toJson());
  }

  Future<void> deleteTask(String id) async {
    await _tasksBox.delete(id);
  }

  Future<void> saveAllTasks(List<Task> tasks) async {
    await _tasksBox.clear();
    for (final task in tasks) {
      await _tasksBox.put(task.id, task.toJson());
    }
  }

  // Sessions
  List<PomodoroSession> getAllSessions() {
    return _sessionsBox.values
        .map((map) => PomodoroSession.fromJson(Map<String, dynamic>.from(map)))
        .toList();
  }

  Future<void> saveSession(PomodoroSession session) async {
    await _sessionsBox.put(session.id, session.toJson());
  }

  List<PomodoroSession> getSessionsForDate(DateTime date) {
    return getAllSessions().where((s) {
      return s.completedAt.year == date.year &&
          s.completedAt.month == date.month &&
          s.completedAt.day == date.day;
    }).toList();
  }

  List<PomodoroSession> getSessionsInRange(DateTime start, DateTime end) {
    return getAllSessions().where((s) {
      return s.completedAt.isAfter(start) && s.completedAt.isBefore(end);
    }).toList();
  }

  /// Removes all tasks and sessions from this device (settings are kept).
  Future<void> clearTasksAndSessions() async {
    await _tasksBox.clear();
    await _sessionsBox.clear();
  }

  // Task tombstones: ids of tasks deleted on this device that the cloud
  // hasn't been told about yet, with the time of deletion.
  static const String _tombstonesKey = 'taskTombstones';

  Map<String, DateTime> getTaskTombstones() {
    final raw = _settingsBox.get(_tombstonesKey) as Map?;
    if (raw == null) return {};
    return {
      for (final e in raw.entries)
        e.key as String: DateTime.parse(e.value as String),
    };
  }

  Future<void> addTaskTombstone(String id, DateTime deletedAt) async {
    final current = getTaskTombstones()..[id] = deletedAt;
    await _saveTombstones(current);
  }

  Future<void> removeTaskTombstones(Iterable<String> ids) async {
    final current = getTaskTombstones();
    for (final id in ids) {
      current.remove(id);
    }
    await _saveTombstones(current);
  }

  Future<void> _saveTombstones(Map<String, DateTime> tombstones) async {
    await _settingsBox.put(_tombstonesKey, {
      for (final e in tombstones.entries) e.key: e.value.toIso8601String(),
    });
  }

  // Settings
  dynamic getSetting(String key, {dynamic defaultValue}) {
    return _settingsBox.get(key, defaultValue: defaultValue);
  }

  Future<void> saveSetting(String key, dynamic value) async {
    await _settingsBox.put(key, value);
  }

  Future<void> deleteSetting(String key) async {
    await _settingsBox.delete(key);
  }
}
