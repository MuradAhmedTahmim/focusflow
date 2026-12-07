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

  // _AppState sits above MaterialApp, so dialogs shown from here need the
  // navigator's context.
  final _navigatorKey = GlobalKey<NavigatorState>();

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
    // signed in (FirestoreService needs a uid) and subscribed, and the data
    // on this device belongs to that account.
    bool canSync() {
      final user = authProvider.user;
      return user != null &&
          subscriptionProvider.isPremium &&
          syncProvider.ownsLocalData(user.uid);
    }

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

    // Decide who owns this device's data before anything syncs. Data left
    // by a different account is only kept or removed on the user's say-so.
    Future<void> resolveLocalDataOwner(String uid, String? email) async {
      if (syncProvider.needsOwnerDecision(uid)) {
        final keep = await _askAboutOtherAccountData(syncProvider);
        // Unanswered, or the account changed meanwhile: decide next time.
        if (keep == null || authProvider.user?.uid != uid) return;
        if (!keep) {
          timerProvider.setActiveTask(null);
          await syncProvider.discardLocalData(
              uid, email, taskProvider, statsProvider);
        }
      }
      await syncProvider.claimLocalData(uid, email);
      maybeSyncOnEligibility();
    }

    var currentUid = authProvider.user?.uid;
    if (authProvider.user case final user?) {
      // Already signed in at launch: the listener below won't fire for this
      // account, so tie RevenueCat to it here (a no-op if it already is).
      subscriptionProvider.loginUser(user.uid);
      resolveLocalDataOwner(user.uid, user.email);
    }

    authProvider.addListener(() {
      final user = authProvider.user;
      // AuthProvider also notifies for loading/error changes.
      if (user?.uid != currentUid) {
        currentUid = user?.uid;
        // Keep RevenueCat's user identity in step with Firebase auth so
        // entitlements follow the account across devices.
        if (user != null) {
          subscriptionProvider.loginUser(user.uid);
          resolveLocalDataOwner(user.uid, user.email);
        } else {
          subscriptionProvider.logoutUser();
        }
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

  /// Asks whether tasks and sessions left on this device by another account
  /// should be kept in the account now signing in. Returns null if the
  /// question couldn't be shown.
  Future<bool?> _askAboutOtherAccountData(SyncProvider sync) async {
    final navContext = _navigatorKey.currentContext;
    if (navContext == null) return null;

    final tasks = sync.localTaskCount;
    final sessions = sync.localSessionCount;
    final parts = [
      if (tasks > 0) '$tasks ${tasks == 1 ? 'task' : 'tasks'}',
      if (sessions > 0)
        '$sessions focus ${sessions == 1 ? 'session' : 'sessions'}',
    ];
    final from = sync.localDataOwnerEmail ?? 'another account';

    return showDialog<bool>(
      context: navContext,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Data from another account'),
          content: Text(
            'This device has ${parts.join(' and ')} from $from.\n\n'
            'Keep them in the account you just signed in with, or remove them '
            'from this device?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Remove'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Keep'),
            ),
          ],
        ),
      ),
    );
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
      navigatorKey: _navigatorKey,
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
