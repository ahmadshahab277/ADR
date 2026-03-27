// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:disaster_sos_app/main.dart';
import 'package:disaster_sos_app/providers/auth_provider.dart';
import 'package:disaster_sos_app/providers/emergency_provider.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => EmergencyProvider()),
        ],
        child: const DisasterSOSApp(),
      ),
    );

    // Wait for initial build
    await tester.pump();

    // Verify that the app builds without errors
    expect(find.byType(MaterialApp), findsOneWidget);

    // Wait for the splash screen timer (2 seconds) and navigation
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));

    // Verify app is still running
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  test('DisasterSOSApp can be instantiated', () {
    // Test that the app widget can be created
    const app = DisasterSOSApp();
    expect(app, isNotNull);
  });
}
