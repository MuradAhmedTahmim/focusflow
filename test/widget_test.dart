import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import 'package:focusflow/providers/timer_provider.dart';
import 'package:focusflow/providers/task_provider.dart';
import 'package:focusflow/services/local_storage_service.dart';
import 'package:focusflow/screens/home_screen.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    // HomeScreen reads TaskProvider, which is backed by Hive. Initialize Hive
    // against a temp dir so we don't depend on path_provider in tests.
    tempDir = await Directory.systemTemp.createTemp('focusflow_test');
    Hive.init(tempDir.path);
    await Hive.openBox<Map>('tasks');
    await Hive.openBox('settings');
    await Hive.openBox<Map>('sessions');
  });

  tearDownAll(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  testWidgets('Timer starts at 25:00', (WidgetTester tester) async {
    // Use a phone-sized surface; the default 800x600 is too short for
    // HomeScreen's vertical layout and triggers a spurious overflow.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => TimerProvider()),
          ChangeNotifierProvider(
              create: (_) => TaskProvider(LocalStorageService())),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Focus Time'), findsOneWidget);
  });
}
