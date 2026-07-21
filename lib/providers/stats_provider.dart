import 'package:flutter/foundation.dart';
import '../models/pomodoro_session.dart';
export '../models/pomodoro_session.dart' show SessionType, PomodoroSession;
import '../services/local_storage_service.dart';

class StatsProvider extends ChangeNotifier {
  final LocalStorageService _storage;
  List<PomodoroSession> _sessions = [];

  // Invoked after a new session is recorded so a listener (e.g. SyncProvider)
  // can push it to the cloud.
  void Function(PomodoroSession)? onSessionAdded;

  StatsProvider(this._storage) {
    loadSessions();
  }

  List<PomodoroSession> get sessions => _sessions;

  void loadSessions() {
    _sessions = _storage.getAllSessions();
    _sessions.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    notifyListeners();
  }

  Future<void> addSession(PomodoroSession session) async {
    await _storage.saveSession(session);
    _sessions.insert(0, session);
    notifyListeners();
    onSessionAdded?.call(session);
  }

  int get totalSessions => _sessions.where((s) => s.type == SessionType.work).length;

  int get todayFocusMinutes {
    final now = DateTime.now();
    return _sessions
        .where((s) =>
            s.type == SessionType.work &&
            s.completedAt.year == now.year &&
            s.completedAt.month == now.month &&
            s.completedAt.day == now.day)
        .fold(0, (sum, s) => sum + s.durationSeconds) ~/
        60;
  }

  int get todaySessions {
    final now = DateTime.now();
    return _sessions
        .where((s) =>
            s.type == SessionType.work &&
            s.completedAt.year == now.year &&
            s.completedAt.month == now.month &&
            s.completedAt.day == now.day)
        .length;
  }

  List<int> get weeklyMinutes {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final result = List.filled(7, 0);

    for (final session in _sessions) {
      if (session.type != SessionType.work) continue;
      final diff = session.completedAt.difference(DateTime(monday.year, monday.month, monday.day)).inDays;
      if (diff >= 0 && diff < 7) {
        result[diff] += session.durationSeconds ~/ 60;
      }
    }
    return result;
  }

  int get currentStreak {
    if (_sessions.isEmpty) return 0;

    final workSessions = _sessions.where((s) => s.type == SessionType.work).toList();
    if (workSessions.isEmpty) return 0;

    int streak = 0;
    var checkDate = DateTime.now();

    final todayHasSession = workSessions.any((s) =>
        s.completedAt.year == checkDate.year &&
        s.completedAt.month == checkDate.month &&
        s.completedAt.day == checkDate.day);

    if (!todayHasSession) {
      checkDate = checkDate.subtract(const Duration(days: 1));
    }

    while (true) {
      final hasSession = workSessions.any((s) =>
          s.completedAt.year == checkDate.year &&
          s.completedAt.month == checkDate.month &&
          s.completedAt.day == checkDate.day);

      if (hasSession) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int get longestStreak {
    if (_sessions.isEmpty) return 0;

    final workSessions = _sessions.where((s) => s.type == SessionType.work).toList();
    if (workSessions.isEmpty) return 0;

    final dates = workSessions
        .map((s) => DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day))
        .toSet()
        .toList()
      ..sort();

    int maxStreak = 1;
    int current = 1;

    for (int i = 1; i < dates.length; i++) {
      if (dates[i].difference(dates[i - 1]).inDays == 1) {
        current++;
        if (current > maxStreak) maxStreak = current;
      } else {
        current = 1;
      }
    }
    return maxStreak;
  }

  double get averageDailyMinutes {
    if (_sessions.isEmpty) return 0;

    final workSessions = _sessions.where((s) => s.type == SessionType.work).toList();
    if (workSessions.isEmpty) return 0;

    final dates = workSessions
        .map((s) => DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day))
        .toSet();

    final totalMinutes = workSessions.fold(0, (sum, s) => sum + s.durationSeconds) / 60;
    return totalMinutes / dates.length;
  }
}
