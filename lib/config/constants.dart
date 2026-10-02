class AppConstants {
  static const int workDuration = 25 * 60;
  static const int shortBreakDuration = 5 * 60;
  static const int longBreakDuration = 15 * 60;
  static const int sessionsBeforeLongBreak = 4;

  /// Number of task categories free users may create (beyond 'General').
  /// Creating more requires FocusFlow Pro.
  static const int freeCategoryLimit = 2;

  // Legal pages, served by Firebase Hosting from /hosting (see firebase.json).
  static const String _siteUrl = 'https://focusflow-c7c0c.web.app';
  static const String privacyPolicyUrl = '$_siteUrl/privacy';
  static const String termsUrl = '$_siteUrl/terms';

  static const String supportEmail = 'bismillahstudio.apps@gmail.com';
  static const String supportMailto =
      'mailto:$supportEmail?subject=FocusFlow%20support';

  /// Google Play's own subscription management page.
  static const String manageSubscriptionsUrl =
      'https://play.google.com/store/account/subscriptions';
}
