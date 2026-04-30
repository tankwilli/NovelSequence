// Basic widget test for NOVA Sequence app

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/app.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: NovaSequenceApp()),
    );
  }

  testWidgets('NOVA Sequence app smoke test', (WidgetTester tester) async {
    await pumpApp(tester);
    expect(find.text('NOVA Sequence'), findsWidgets);
  });

  testWidgets('MainScreen renders bottom NavigationBar with 4 tabs',
      (tester) async {
    await pumpApp(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Simulate'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('tapping History tab switches to history screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('History'));
    // Use a fixed pump duration to avoid waiting for infinite pulse animation.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Session Summary'), findsOneWidget);
  });

  testWidgets('tapping Simulate tab switches to simulation screen',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Simulate'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Monte Carlo Simulation'), findsOneWidget);
  });

  testWidgets('tapping Settings tab switches to settings screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Bankroll Setup'), findsOneWidget);
  });

  testWidgets('AppBar reset button shows Session reset snackbar', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Reset Session'));
    await tester.pump();
    expect(find.text('Session reset'), findsOneWidget);
  });

  testWidgets('AppBar pause button pauses and resume button resumes session',
      (tester) async {
    await pumpApp(tester);
    // Initially not paused — button shows pause icon
    expect(find.byTooltip('Pause Session'), findsOneWidget);

    await tester.tap(find.byTooltip('Pause Session'));
    await tester.pump();

    // Now paused — button flips to resume
    expect(find.byTooltip('Resume Session'), findsOneWidget);

    await tester.tap(find.byTooltip('Resume Session'));
    await tester.pump();

    expect(find.byTooltip('Pause Session'), findsOneWidget);
  });
}
