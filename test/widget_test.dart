import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:focusflow/providers/timer_provider.dart';
import 'package:focusflow/screens/home_screen.dart';

void main() {
  testWidgets('Timer starts at 25:00', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider(
          create: (_) => TimerProvider(),
          child: const HomeScreen(),
        ),
      ),
    );

    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Focus Time'), findsOneWidget);
  });
}
