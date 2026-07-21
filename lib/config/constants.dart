class AppConstants {
  static const int workDuration = 25 * 60;
  static const int shortBreakDuration = 5 * 60;
  static const int longBreakDuration = 15 * 60;
  static const int sessionsBeforeLongBreak = 4;

  /// Number of task categories free users may create (beyond 'General').
  /// Creating more requires FocusFlow Pro.
  static const int freeCategoryLimit = 2;
}
