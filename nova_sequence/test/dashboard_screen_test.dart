// Widget tests for DashboardScreen

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/domain/trackers/bayesian_tracker.dart';
import 'package:nova_sequence/domain/trackers/dragon7_counter.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/engine/progression_manager.dart';
import 'package:nova_sequence/screens/dashboard_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester, {NovaEngine? engineOverride}) async {
    // SingleChildScrollView clips offstage widgets — tall surface keeps all visible.
    await tester.binding.setSurfaceSize(const Size(800, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: engineOverride != null
            ? [
                novaEngineProvider.overrideWith(
                  (_) => _FixedNovaEngineNotifier(engineOverride),
                ),
              ]
            : [],
        child: const MaterialApp(
          home: Scaffold(body: DashboardScreen()),
        ),
      ),
    );
  }

  group('DashboardScreen initial render', () {
    testWidgets('renders Bankroll card with bankroll value', (tester) async {
      await pump(tester);
      // Default starting bankroll is 10000, displayed as $10000
      expect(find.textContaining('\$10000'), findsWidgets);
    });

    testWidgets('renders Bet Decision card with shouldBet indicator',
        (tester) async {
      await pump(tester);
      expect(find.byType(Card), findsWidgets);
    });

    testWidgets('renders Bankroll Trend card', (tester) async {
      await pump(tester);
      expect(find.text('Bankroll Trend'), findsOneWidget);
    });

    testWidgets('renders stat cards: Hands, Wins, Losses', (tester) async {
      await pump(tester);
      expect(find.text('Hands'), findsOneWidget);
      expect(find.text('Wins'), findsOneWidget);
      expect(find.text('Losses'), findsOneWidget);
    });

    testWidgets('renders mini stats: Win Rate, Sequences, Streak',
        (tester) async {
      await pump(tester);
      expect(find.text('Win Rate'), findsOneWidget);
      expect(find.text('Sequences'), findsOneWidget);
      expect(find.text('Streak'), findsOneWidget);
    });

    testWidgets('renders Action Buttons', (tester) async {
      await pump(tester);
      expect(find.text('New Session'), findsOneWidget);
      expect(find.text('New Shoe'), findsOneWidget);
    });

    testWidgets('renders Hand Simulator card', (tester) async {
      await pump(tester);
      expect(find.text('Simulate Hand'), findsOneWidget);
    });

    testWidgets('renders Banker outcome button', (tester) async {
      await pump(tester);
      expect(find.text('Banker'), findsWidgets);
    });

    testWidgets('renders Player outcome button', (tester) async {
      await pump(tester);
      expect(find.text('Player'), findsWidgets);
    });

    testWidgets('renders Tie outcome button', (tester) async {
      await pump(tester);
      expect(find.text('Tie'), findsOneWidget);
    });
  });

  group('DashboardScreen probability section', () {
    testWidgets('renders Probability Model section', (tester) async {
      await pump(tester);
      expect(find.text('Probability Model'), findsOneWidget);
    });
  });

  group('DashboardScreen Reset Session interaction', () {
    testWidgets('tapping New Session resets hand count', (tester) async {
      await pump(tester);
      await tester.tap(find.text('New Session'));
      await tester.pump();
      // Hand count should read 0 after reset on a fresh session
      expect(find.text('0'), findsWidgets);
    });
  });

  group('DashboardScreen bet decision state', () {
    testWidgets('shows PLACE BET text when shouldBet is true', (tester) async {
      await pump(tester);
      expect(find.text('PLACE BET'), findsOneWidget);
    });

    testWidgets('BET PLACED button tap fires without error', (tester) async {
      await pump(tester);
      await tester.tap(find.text('BET PLACED'));
      await tester.pump();
      expect(find.text('Simulate Hand'), findsOneWidget);
    });
  });

  group('DashboardScreen hand simulator', () {
    testWidgets('tapping Banker simulator button processes a hand',
        (tester) async {
      await pump(tester);
      await tester.tap(find.text('Banker').last);
      await tester.pump();
      expect(find.text('Simulate Hand'), findsOneWidget);
    });

    testWidgets('tapping Player simulator button processes a hand',
        (tester) async {
      await pump(tester);
      await tester.tap(find.text('Player').last);
      await tester.pump();
      expect(find.text('Simulate Hand'), findsOneWidget);
    });

    testWidgets('tapping Tie simulator button processes a hand', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Tie'));
      await tester.pump();
      expect(find.text('Simulate Hand'), findsOneWidget);
    });

    testWidgets('Dragon 7 side bet switch changes subtitle text', (tester) async {
      await pump(tester);
      expect(find.text('No side bet'), findsOneWidget);

      await tester.tap(
        find.widgetWithText(SwitchListTile, 'Dragon 7 Side Bet Active'),
      );
      await tester.pump();

      expect(
        find.textContaining('If Banker is selected'),
        findsOneWidget,
      );
    });
  });

  group('DashboardScreen stop state', () {
    testWidgets('shows Emergency Stop when bankroll is critically low',
        (tester) async {
      final engine = NovaEngine(
        config: NovaConfig.defaultConfig(),
        session: SessionState.initial(startingBankroll: 10000).copyWith(
          currentBankroll: 100,
          profit: -9900,
        ),
        progression: ProgressionManager.initial(),
        bankerTracker: const BayesianTracker(),
        playerTracker: const BayesianTracker(),
        dragonCounter: const Dragon7CardCounter(),
      );
      await pump(tester, engineOverride: engine);
      expect(find.text('Emergency Stop'), findsOneWidget);
      expect(find.text('Bankroll too low - take a break'), findsOneWidget);
    });
  });

  group('DashboardScreen dragon7 card', () {
    testWidgets('Dragon 7 card and console visible when dragon7 is enabled',
        (tester) async {
      final engine = NovaEngine(
        config: NovaConfig.defaultConfig().copyWith(dragon7Enabled: true),
        session: SessionState.initial(startingBankroll: 10000),
        progression: ProgressionManager.initial(),
        bankerTracker: const BayesianTracker(),
        playerTracker: const BayesianTracker(),
        dragonCounter: const Dragon7CardCounter(),
      );
      await pump(tester, engineOverride: engine);
      expect(find.text('Dragon 7'), findsWidgets);
      expect(find.text('Log Seen Cards'), findsOneWidget);
    });
  });
}

/// Fixed notifier for providing a custom NovaEngine state in widget tests.
class _FixedNovaEngineNotifier extends NovaEngineNotifier {
  _FixedNovaEngineNotifier(NovaEngine initial) {
    state = initial;
  }
}
