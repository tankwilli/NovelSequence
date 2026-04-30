// Widget tests for SettingsScreen

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/screens/settings_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    // Settings uses ListView — large surface ensures all sections are built.
    await tester.binding.setSurfaceSize(const Size(800, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SettingsScreen()),
        ),
      ),
    );
  }

  Future<void> pumpWide(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SettingsScreen()),
        ),
      ),
    );
  }

  group('SettingsScreen section headers', () {
    testWidgets('renders Bankroll Setup section', (tester) async {
      await pump(tester);
      expect(find.text('Bankroll Setup'), findsOneWidget);
    });

    testWidgets('renders Progression section', (tester) async {
      await pump(tester);
      expect(find.text('Progression'), findsOneWidget);
    });

    testWidgets('renders Betting section', (tester) async {
      await pump(tester);
      expect(find.text('Betting'), findsOneWidget);
    });

    testWidgets('renders Stop Rules section', (tester) async {
      await pump(tester);
      expect(find.text('Stop Rules'), findsOneWidget);
    });

    testWidgets('renders Dragon 7 Card Counting section', (tester) async {
      await pump(tester);
      expect(find.text('Dragon 7 Card Counting'), findsOneWidget);
    });
  });

  group('SettingsScreen bankroll controls', () {
    testWidgets('renders Starting Bankroll label and text field', (tester) async {
      await pump(tester);
      expect(find.text('Starting Bankroll'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('renders Start button', (tester) async {
      await pump(tester);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('renders preset bankroll chips', (tester) async {
      await pump(tester);
      expect(find.text('\$5000'), findsOneWidget);
      // $10000 also appears in Table Maximum dropdown, so use findsWidgets
      expect(find.text('\$10000'), findsWidgets);
    });

    testWidgets('tapping a preset chip updates the text field', (tester) async {
      await pump(tester);
      await tester.tap(find.text('\$5000'));
      await tester.pump();
      // The TextField should now contain '5000'
      final tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.controller?.text, '5000');
    });
  });

  group('SettingsScreen betting controls', () {
    testWidgets('renders Preferred Bet switch', (tester) async {
      await pump(tester);
      expect(find.text('Preferred Bet'), findsOneWidget);
    });

    testWidgets('renders Table Minimum and Table Maximum', (tester) async {
      await pump(tester);
      expect(find.text('Table Minimum'), findsOneWidget);
      expect(find.text('Table Maximum'), findsOneWidget);
    });

    testWidgets('renders Unit Size slider', (tester) async {
      await pump(tester);
      expect(find.text('Unit Size'), findsOneWidget);
    });
  });

  group('SettingsScreen stop rules', () {
    testWidgets('renders Stop Loss and Take Profit controls', (tester) async {
      await pump(tester);
      expect(find.text('Stop Loss'), findsOneWidget);
      expect(find.text('Take Profit'), findsOneWidget);
    });

    testWidgets('renders Max Consecutive Losses stepper', (tester) async {
      await pump(tester);
      expect(find.text('Max Consecutive Losses'), findsOneWidget);
    });

    testWidgets('renders Max Session Hands dropdown', (tester) async {
      await pump(tester);
      expect(find.text('Max Session Hands'), findsOneWidget);
    });

    testWidgets('renders Signal Threshold control', (tester) async {
      await pump(tester);
      expect(find.text('Signal Threshold'), findsOneWidget);
    });
  });

  group('SettingsScreen Dragon 7', () {
    testWidgets('renders Enable Dragon 7 Betting toggle', (tester) async {
      await pump(tester);
      expect(find.text('Enable Dragon 7 Betting'), findsOneWidget);
    });
  });

  group('SettingsScreen Current Session stats', () {
    testWidgets('renders Current Session section with quick stats', (tester) async {
      await pump(tester);
      expect(find.text('Current Session'), findsOneWidget);
      expect(find.text('Current Bankroll'), findsOneWidget);
      expect(find.text('Hands Played'), findsOneWidget);
      expect(find.text('Profit/Loss'), findsOneWidget);
    });
  });

  group('SettingsScreen Start button', () {
    testWidgets('tapping Start with default bankroll shows snackbar',
        (tester) async {
      await pump(tester);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(find.textContaining('Session started'), findsOneWidget);
    });

    testWidgets('invalid bankroll shows validation snackbar', (tester) async {
      await pump(tester);

      await tester.enterText(find.byType(TextField), '0');
      await tester.tap(find.text('Start'));
      await tester.pump();

      expect(find.text('Enter a valid bankroll amount.'), findsOneWidget);
    });
  });

  group('SettingsScreen reset defaults', () {
    testWidgets('renders reset config defaults action', (tester) async {
      await pump(tester);
      expect(find.text('Reset Config To Defaults'), findsOneWidget);
    });
  });

  group('SettingsScreen Reset Session dialog', () {
    testWidgets('tapping Reset Session shows confirmation dialog',
        (tester) async {
      await pump(tester);
      await tester.tap(find.text('Reset Session'));
      await tester.pumpAndSettle();
      expect(find.text('Reset Session?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);
    });

    testWidgets('tapping Cancel dismisses the dialog', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Reset Session'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Reset Session?'), findsNothing);
    });

    testWidgets('tapping Reset confirms and shows snackbar', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Reset Session'));
      await tester.pumpAndSettle();
      // The dialog has a 'Reset' button
      await tester.tap(find.widgetWithText(ElevatedButton, 'Reset'));
      await tester.pump();
      expect(find.text('Session reset'), findsOneWidget);
    });
  });

  group('SettingsScreen Dragon 7 interaction', () {
    testWidgets('enabling Dragon 7 reveals Min True Count control',
        (tester) async {
      await pump(tester);
      expect(find.text('Min True Count'), findsNothing);

      await tester.tap(
        find.widgetWithText(SwitchListTile, 'Enable Dragon 7 Betting'),
      );
      await tester.pump();

      expect(find.text('Min True Count'), findsOneWidget);
    });
  });

  group('SettingsScreen interaction responses', () {
    testWidgets('toggling Preferred Bet switch changes subtitle to Player',
        (tester) async {
      await pump(tester);
      expect(find.text('Banker'), findsOneWidget);

      // The Preferred Bet ListTile contains the Switch
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Preferred Bet'),
          matching: find.byType(Switch),
        ),
      );
      await tester.pump();

      expect(find.text('Player'), findsOneWidget);
    });

    testWidgets('tapping Max Consecutive Losses + increments count',
        (tester) async {
      await pump(tester);
      // Default is 4; tap + (first IconButton with add icon)
      await tester.tap(find.widgetWithIcon(IconButton, Icons.add).first);
      await tester.pump();
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('tapping Max Consecutive Losses - decrements count',
        (tester) async {
      await pump(tester);
      // Default is 4; tap - (first IconButton with remove icon)
      await tester.tap(find.widgetWithIcon(IconButton, Icons.remove).first);
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('SettingsScreen wide layout', () {
    testWidgets('renders key sections on wide surfaces', (tester) async {
      await pumpWide(tester);
      expect(find.text('Bankroll Setup'), findsOneWidget);
      expect(find.text('Live Bet Preview'), findsOneWidget);
      expect(find.text('Progression'), findsOneWidget);
      expect(find.text('Current Session'), findsOneWidget);
    });
  });
}
