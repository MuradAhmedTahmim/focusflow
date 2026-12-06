import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/onboarding_screen.dart';
import 'providers/timer_provider.dart';
import 'providers/task_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/stats_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/sync_provider.dart';
import 'providers/subscription_provider.dart';
import 'services/audio_service.dart';
import 'services/notification_service.dart';
import 'utils/paywall_helper.dart';
import 'config/theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  int _currentIndex = 0;
  bool _showOnboarding = false;
  bool _loaded = false;

  final _screens = const [
    HomeScreen(),
    TasksScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _wireProviders();
      _maybeShowUpgradeModal();
    });
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('onboarding_complete') ?? false;
    // Stamp the first launch so the 7-day upgrade prompt has a reference point.
    if (!prefs.containsKey('first_launch_at')) {
      await prefs.setString(
          'first_launch_at', DateTime.now().toIso8601String());
    }
    setState(() {
      _showOnboarding = !completed;
      _loaded = true;
    });
    // Ask for notification permission only once the user knows what the app
    // does: after onboarding (see onComplete below), not on first launch.
    if (completed) _requestNotificationPermission();
  }

  Future<void> _requestNotificationPermission() async {
    try {
      await NotificationService().requestPermissions();
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
  }

  /// One-time nudge to upgrade, shown once the user has had the app for a
  /// week. Never shown to premium users, during onboarding, or twice.
  Future<void> _maybeShowUpgradeModal() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('upgrade_modal_shown') ?? false) return;

    final firstLaunchStr = prefs.getString('first_launch_at');
    if (firstLaunchStr == null) return;
    final firstLaunch = DateTime.tryParse(firstLaunchStr);
    if (firstLaunch == null) return;
    if (DateTime.now().difference(firstLaunch).inDays < 7) return;

    if (!mounted || _showOnboarding) return;
    final sub = context.read<SubscriptionProvider>();
    if (sub.isPremium) return;

    await prefs.setBool('upgrade_modal_shown', true);
    if (!mounted) return;
    PaywallHelper.showPaywallIfNeeded(context);
  }

  void _wireProviders() {
    final timerProvider = context.read<TimerProvider>();
    final taskProvider = context.read<TaskProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final statsProvider = context.read<StatsProvider>();
    final authProvider = context.read<AuthProvider>();
    final syncProvider = context.read<SyncProvider>();
    final subscriptionProvider = context.read<SubscriptionProvider>();

    timerProvider.updateDurations(
      workDuration: settingsProvider.workDuration,
      shortBreakDuration: settingsProvider.shortBreakDuration,
      longBreakDuration: settingsProvider.longBreakDuration,
    );
    timerProvider.setAutoStart(
      breaks: settingsProvider.autoStartBreaks,
      work: settingsProvider.autoStartWork,
    );

    timerProvider.onWorkSessionComplete = () {
      final activeId = timerProvider.activeTaskId;
      if (activeId != null) {
        taskProvider.incrementPomodoro(activeId);
      }
    };

    timerProvider.onSessionSaved = (session) {
      statsProvider.addSession(session);
    };

    // Now that completions are wired, pick up a session left running (or
    // finished) when the app was last killed.
    timerProvider.restore();

    // Cloud sync is a premium feature: only push when the user is both
    // signed in (FirestoreService needs a uid) and subscribed.
    bool canSync() =>
        authProvider.isSignedIn && subscriptionProvider.isPremium;

    taskProvider.onTaskSaved = (task) {
      if (canSync()) syncProvider.pushTask(task);
    };
    taskProvider.onTaskDeleted = (id, deletedAt) {
      // A deleted task can't stay linked to the timer.
      if (timerProvider.activeTaskId == id) timerProvider.setActiveTask(null);
      if (canSync()) syncProvider.pushTaskDeletion(id, deletedAt);
    };
    statsProvider.onSessionAdded = (session) {
      if (canSync()) syncProvider.pushSession(session);
    };

    // Run a full merge whenever the user becomes eligible — either by signing
    // in while premium, or by upgrading to premium while already signed in.
    var wasEligible = canSync();
    if (wasEligible) {
      syncProvider.syncOnLogin(taskProvider, statsProvider);
    }
    void maybeSyncOnEligibility() {
      final eligible = canSync();
      if (eligible && !wasEligible) {
        syncProvider.syncOnLogin(taskProvider, statsProvider);
      }
      wasEligible = eligible;
    }

    authProvider.addListener(() {
      // Keep RevenueCat's user identity in step with Firebase auth so
      // entitlements follow the account across devices.
      final user = authProvider.user;
      if (user != null) {
        subscriptionProvider.loginUser(user.uid);
      } else {
        subscriptionProvider.logoutUser();
      }
      maybeSyncOnEligibility();
    });
    subscriptionProvider.addListener(maybeSyncOnEligibility);

    // Ambient sounds are Pro-only; stop playback if the subscription lapses.
    final audioService = context.read<AudioService>();
    subscriptionProvider.addListener(() {
      if (!subscriptionProvider.isPremium &&
          audioService.currentSound != AmbientSound.none) {
        audioService.stop();
      }
    });

    settingsProvider.addListener(() {
      timerProvider.updateDurations(
        workDuration: settingsProvider.workDuration,
        shortBreakDuration: settingsProvider.shortBreakDuration,
        longBreakDuration: settingsProvider.longBreakDuration,
      );
      timerProvider.setAutoStart(
        breaks: settingsProvider.autoStartBreaks,
        work: settingsProvider.autoStartWork,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isDarkMode = settings.isDarkMode;
    // Custom accent themes are a Pro feature; fall back to the default seed
    // if the subscription lapses.
    final isPremium = context.watch<SubscriptionProvider>().isPremium;
    final seed = isPremium ? settings.accentColor : AppTheme.primaryColor;

    return MaterialApp(
      title: 'FocusFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(seed),
      darkTheme: AppTheme.darkTheme(seed),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _loaded
          ? (_showOnboarding
              ? OnboardingScreen(
                  onComplete: () {
                    setState(() => _showOnboarding = false);
                    _requestNotificationPermission();
                  },
                )
              : _buildMainScreen())
          : const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
    );
  }

  Widget _buildMainScreen() {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Timer',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
