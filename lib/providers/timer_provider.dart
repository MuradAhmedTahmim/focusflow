import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/constants.dart';
import '../models/pomodoro_session.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';

enum TimerState { idle, running, paused }

typedef SessionCompleteCallback = void Function(PomodoroSession session);

class TimerProvider extends ChangeNotifier {
  TimerState _state = TimerState.idle;
  SessionType _sessionType = SessionType.work;
  int _remainingSeconds = AppConstants.workDuration;
  int _completedPomodoros = 0;
  DateTime? _endTime;
  DateTime? _startTime;
  Timer? _timer;
  String? _activeTaskId;
  VoidCallback? onWorkSessionComplete;
  SessionCompleteCallback? onSessionSaved;

  int _workDuration = AppConstants.workDuration;
  int _shortBreakDuration = AppConstants.shortBreakDuration;
  int _longBreakDuration = AppConstants.longBreakDuration;

  bool _autoStartBreaks = false;
  bool _autoStartWork = false;

  /// Length of the session in progress, fixed when it starts so a settings
  /// change mid-session doesn't alter what gets recorded.
  int? _sessionDuration;

  final NotificationService _notificationService = NotificationService();

  /// Where the timer state is saved so a running session survives the app
  /// being killed in the background. Null in tests that don't need it.
  final LocalStorageService? _storage;
  static const String _stateKey = 'timerState';

  TimerProvider([this._storage]);

  TimerState get state => _state;
  SessionType get sessionType => _sessionType;
  int get remainingSeconds => _remainingSeconds;
  int get completedPomodoros => _completedPomodoros;
  String? get activeTaskId => _activeTaskId;

  int get totalSeconds => _sessionDuration ?? _getDurationForType(_sessionType);

  double get progress {
    if (totalSeconds == 0) return 0;
    return (1 - (_remainingSeconds / totalSeconds)).clamp(0.0, 1.0);
  }

  String get timeDisplay {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get sessionLabel {
    switch (_sessionType) {
      case SessionType.work:
        return 'Focus Time';
      case SessionType.shortBreak:
        return 'Short Break';
      case SessionType.longBreak:
        return 'Long Break';
    }
  }

  void updateDurations({
    required int workDuration,
    required int shortBreakDuration,
    required int longBreakDuration,
  }) {
    _workDuration = workDuration;
    _shortBreakDuration = shortBreakDuration;
    _longBreakDuration = longBreakDuration;
    if (_state == TimerState.idle) {
      _remainingSeconds = _getDurationForType(_sessionType);
      notifyListeners();
    }
  }

  void setActiveTask(String? taskId) {
    _activeTaskId = taskId;
    _persist();
    notifyListeners();
  }

  void setAutoStart({required bool breaks, required bool work}) {
    _autoStartBreaks = breaks;
    _autoStartWork = work;
  }

  void setSessionType(SessionType type) {
    if (_state != TimerState.idle) return;
    _sessionType = type;
    _remainingSeconds = _getDurationForType(type);
    _persist();
    notifyListeners();
  }

  void start() {
    if (_state == TimerState.running) return;

    _startTime ??= DateTime.now();
    _sessionDuration ??= _remainingSeconds;
    _endTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    _state = TimerState.running;
    _startTicking();
    _scheduleNotification();
    _persist();
    notifyListeners();
  }

  void pause() {
    if (_state != TimerState.running) return;

    _timer?.cancel();
    _state = TimerState.paused;
    _endTime = null;
    _notificationService.cancelAll();
    _persist();
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _state = TimerState.idle;
    _remainingSeconds = _getDurationForType(_sessionType);
    _endTime = null;
    _startTime = null;
    _sessionDuration = null;
    _notificationService.cancelAll();
    _persist();
    notifyListeners();
  }

  /// Restores the timer saved by an earlier run of the app. Call once, after
  /// [onSessionSaved] / [onWorkSessionComplete] are wired, so a session that
  /// finished while the app was dead still gets recorded.
  void restore() {
    final raw = _storage?.getSetting(_stateKey);
    if (raw is! Map) return;
    try {
      _sessionType = SessionType.values[raw['type'] as int];
      _completedPomodoros = raw['completedPomodoros'] as int? ?? 0;
      _activeTaskId = raw['activeTaskId'] as String?;
      final state = TimerState.values[raw['state'] as int];
      if (state == TimerState.idle) {
        _remainingSeconds = _getDurationForType(_sessionType);
        notifyListeners();
        return;
      }
      _startTime = DateTime.parse(raw['startTime'] as String);
      _sessionDuration = raw['sessionDuration'] as int;
      if (state == TimerState.paused) {
        _state = TimerState.paused;
        _remainingSeconds = raw['remainingSeconds'] as int;
        notifyListeners();
        return;
      }
      final endTime = DateTime.parse(raw['endTime'] as String);
      final remaining = endTime.difference(DateTime.now()).inSeconds;
      if (remaining > 0) {
        // Still running: carry on. The end-of-session notification scheduled
        // before the app died is still pending.
        _state = TimerState.running;
        _endTime = endTime;
        _remainingSeconds = remaining;
        _startTicking();
        notifyListeners();
      } else {
        // Finished while the app wasn't running.
        _onSessionComplete(completedAt: endTime, allowAutoStart: false);
      }
    } catch (e) {
      debugPrint('TimerProvider.restore: ignoring bad saved state: $e');
      _storage?.deleteSetting(_stateKey);
    }
  }

  void _persist() {
    final storage = _storage;
    if (storage == null) return;
    storage.saveSetting(_stateKey, {
      'state': _state.index,
      'type': _sessionType.index,
      'completedPomodoros': _completedPomodoros,
      'activeTaskId': _activeTaskId,
      'startTime': _startTime?.toIso8601String(),
      'endTime': _endTime?.toIso8601String(),
      'remainingSeconds': _remainingSeconds,
      'sessionDuration': _sessionDuration,
    }).catchError((Object e) {
      debugPrint('TimerProvider: failed to save state: $e');
    });
  }

  void _scheduleNotification() {
    final isWork = _sessionType == SessionType.work;
    _notificationService
        .scheduleTimerEnd(
          seconds: _remainingSeconds,
          title: isWork ? 'Focus session complete!' : 'Break is over!',
          body: isWork
              ? 'Great work! Time for a break.'
              : 'Ready to focus again?',
        )
        .catchError((Object e) {
      debugPrint('Failed to schedule timer notification: $e');
    });
  }

  void _startTicking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_endTime == null) return;

      final now = DateTime.now();
      final remaining = _endTime!.difference(now).inSeconds;

      if (remaining <= 0) {
        _onSessionComplete(completedAt: _endTime!);
      } else {
        _remainingSeconds = remaining;
        notifyListeners();
      }
    });
  }

  void _onSessionComplete({
    required DateTime completedAt,
    bool allowAutoStart = true,
  }) {
    _timer?.cancel();
    _remainingSeconds = 0;
    _state = TimerState.idle;
    _endTime = null;

    final session = PomodoroSession(
      id: completedAt.millisecondsSinceEpoch.toString(),
      type: _sessionType,
      durationSeconds: _sessionDuration ?? _getDurationForType(_sessionType),
      startedAt: _startTime ?? completedAt,
      completedAt: completedAt,
      taskId: _activeTaskId,
    );
    onSessionSaved?.call(session);

    if (_sessionType == SessionType.work) {
      _completedPomodoros++;
      onWorkSessionComplete?.call();
    }

    _startTime = null;
    _sessionDuration = null;
    _moveToNextSession();
    _persist();
    notifyListeners();

    // Auto-start the next session if enabled for its type. Only fires on
    // natural completion while the app is running — manual reset()/pause()
    // never reach here, and a session restored after the app was killed
    // would otherwise start late.
    if (!allowAutoStart) return;
    final nextIsWork = _sessionType == SessionType.work;
    if ((nextIsWork && _autoStartWork) || (!nextIsWork && _autoStartBreaks)) {
      start();
    }
  }

  void _moveToNextSession() {
    if (_sessionType == SessionType.work) {
      if (_completedPomodoros % AppConstants.sessionsBeforeLongBreak == 0) {
        _sessionType = SessionType.longBreak;
        _remainingSeconds = _longBreakDuration;
      } else {
        _sessionType = SessionType.shortBreak;
        _remainingSeconds = _shortBreakDuration;
      }
    } else {
      _sessionType = SessionType.work;
      _remainingSeconds = _workDuration;
    }
  }

  int _getDurationForType(SessionType type) {
    switch (type) {
      case SessionType.work:
        return _workDuration;
      case SessionType.shortBreak:
        return _shortBreakDuration;
      case SessionType.longBreak:
        return _longBreakDuration;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
