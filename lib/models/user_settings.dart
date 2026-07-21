class UserSettings {
  final int workDuration;
  final int shortBreakDuration;
  final int longBreakDuration;
  final bool autoStartBreaks;
  final bool autoStartWork;
  final bool isDarkMode;

  const UserSettings({
    this.workDuration = 25 * 60,
    this.shortBreakDuration = 5 * 60,
    this.longBreakDuration = 15 * 60,
    this.autoStartBreaks = false,
    this.autoStartWork = false,
    this.isDarkMode = false,
  });

  UserSettings copyWith({
    int? workDuration,
    int? shortBreakDuration,
    int? longBreakDuration,
    bool? autoStartBreaks,
    bool? autoStartWork,
    bool? isDarkMode,
  }) {
    return UserSettings(
      workDuration: workDuration ?? this.workDuration,
      shortBreakDuration: shortBreakDuration ?? this.shortBreakDuration,
      longBreakDuration: longBreakDuration ?? this.longBreakDuration,
      autoStartBreaks: autoStartBreaks ?? this.autoStartBreaks,
      autoStartWork: autoStartWork ?? this.autoStartWork,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }
}
