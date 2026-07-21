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
    });
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('onboarding_complete') ?? false;
    setState(() {
      _showOnboarding = !completed;
      _loaded = true;
    });
  }

  void _wireProviders() {
    final timerProvider = context.read<TimerProvider>();
    final taskProvider = context.read<TaskProvider>();
    final settingsProvider = context.read<SettingsProvider>();
    final statsProvider = context.read<StatsProvider>();
    final authProvider = context.read<AuthProvider>();
    final syncProvider = context.read<SyncProvider>();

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

    // Cloud sync: push local changes up as they happen.
    // TODO(phase6): gate cloud sync behind premium subscription.
    taskProvider.onTasksChanged = () {
      syncProvider.pushAllTasks(taskProvider.tasks);
    };
    statsProvider.onSessionAdded = (session) {
      syncProvider.pushSession(session);
    };

    // On sign-in, merge cloud <-> local data both ways.
    var wasSignedIn = authProvider.isSignedIn;
    if (wasSignedIn) {
      syncProvider.syncOnLogin(taskProvider, statsProvider);
    }
    authProvider.addListener(() {
      if (authProvider.isSignedIn && !wasSignedIn) {
        syncProvider.syncOnLogin(taskProvider, statsProvider);
      }
      wasSignedIn = authProvider.isSignedIn;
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
    final isDarkMode = context.watch<SettingsProvider>().isDarkMode;

    return MaterialApp(
      title: 'FocusFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _loaded
          ? (_showOnboarding
              ? OnboardingScreen(
                  onComplete: () {
                    setState(() => _showOnboarding = false);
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
