import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'providers/timer_provider.dart';
import 'providers/task_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/stats_provider.dart';
import 'providers/sync_provider.dart';
import 'providers/subscription_provider.dart';
import 'services/audio_service.dart';
import 'services/local_storage_service.dart';
import 'services/notification_service.dart';
import 'services/subscription_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase init failed (continuing offline): $e');
  }

  // Route uncaught Flutter errors to Crashlytics once Firebase is up.
  if (firebaseReady) {
    // Don't pollute production crash reports with debug-session errors.
    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(!kDebugMode);
    FlutterError.onError =
        FirebaseCrashlytics.instance.recordFlutterFatalError;
    // Also catch errors thrown asynchronously outside the Flutter framework.
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  try {
    await LocalStorageService.init();
  } catch (e) {
    debugPrint('Local storage init failed: $e');
  }

  try {
    final notificationService = NotificationService();
    await notificationService.init();
    await notificationService.requestPermissions();
  } catch (e) {
    debugPrint('Notification init failed: $e');
  }

  // Configures RevenueCat. No-ops safely while the API key is a placeholder.
  try {
    await SubscriptionService.init();
  } catch (e) {
    debugPrint('Subscription init failed: $e');
  }

  final storage = LocalStorageService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider(storage)),
        ChangeNotifierProvider(create: (_) => StatsProvider(storage)),
        ChangeNotifierProvider(create: (_) => TimerProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider(storage)),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => SyncProvider(storage)),
        ChangeNotifierProvider(create: (_) => SubscriptionProvider()),
        ChangeNotifierProvider.value(value: AudioService()),
      ],
      child: const App(),
    ),
  );
}
