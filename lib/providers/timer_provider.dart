import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/constants.dart';
import '../models/pomodoro_session.dart';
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

  final NotificationService _notificationService = NotificationService();

  TimerState get state => _state;
  SessionType get sessionType => _sessionType;
  int get remainingSeconds => _remainingSeconds;
  int get completedPomodoros => _completedPomodoros;
  String? get activeTaskId => _activeTaskId;

  int get totalSeconds {
    switch (_sessionType) {
      case SessionType.work:
        return _workDuration;
      case SessionType.shortBreak:
        return _shortBreakDuration;
      case SessionType.longBreak:
        return _longBreakDuration;
    }
  }

  double get progress {
    if (totalSeconds == 0) return 0;
    return 1 - (_remainingSeconds / totalSeconds);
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
    notifyListeners();
  }

  void start() {
    if (_state == TimerState.running) return;

    _startTime ??= DateTime.now();
    _endTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
    _state = TimerState.running;
    _startTicking();
    _scheduleNotification();
    notifyListeners();
  }

  void pause() {
    if (_state != TimerState.running) return;

    _timer?.cancel();
    _state = TimerState.paused;
    _endTime = null;
    _notificationService.cancelAll();
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _state = TimerState.idle;
    _remainingSeconds = _getDurationForType(_sessionType);
    _endTime = null;
    _startTime = null;
    _notificationService.cancelAll();
    notifyListeners();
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
        _onSessionComplete();
      } else {
        _remainingSeconds = remaining;
        notifyListeners();
      }
    });
  }

  void _onSessionComplete() {
    _timer?.cancel();
    _remainingSeconds = 0;
    _state = TimerState.idle;

    final session = PomodoroSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: _sessionType,
      durationSeconds: _getDurationForType(_sessionType),
      startedAt: _startTime ?? DateTime.now(),
      completedAt: DateTime.now(),
      taskId: _activeTaskId,
    );
    onSessionSaved?.call(session);

    if (_sessionType == SessionType.work) {
      _completedPomodoros++;
      onWorkSessionComplete?.call();
    }

    _startTime = null;
    _moveToNextSession();
    notifyListeners();

    // Auto-start the next session if enabled for its type. Only fires on
    // natural completion — manual reset()/pause() never reach here.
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
