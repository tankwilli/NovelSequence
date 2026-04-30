// Widget tests for HistoryScreen

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/screens/history_screen.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    NovaEngine? engineOverride,
  }) async {
    // The Session Summary card alone can exceed the default 600px viewport.
    // A tall surface ensures the entire ListView is built and findable.
    await tester.binding.setSurfaceSize(const Size(800, 3000));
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
          home: Scaffold(body: HistoryScreen()),
        ),
      ),
    );
  }

  Future<void> pumpWide(
    WidgetTester tester, {
    NovaEngine? engineOverride,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1400, 2200));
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
          home: Scaffold(body: HistoryScreen()),
        ),
      ),
    );
  }

  group('HistoryScreen empty state', () {
    testWidgets('renders Session Summary card', (tester) async {
      await pump(tester);
      expect(find.text('Session Summary'), findsOneWidget);
    });

    testWidgets('shows no-hands placeholder when history is empty', (tester) async {
      await pump(tester);
      expect(find.text('No hands match the current filters'), findsOneWidget);
    });

    testWidgets('renders Hand History section label', (tester) async {
      await pump(tester);
      expect(find.text('Hand History'), findsOneWidget);
    });

    testWidgets('renders stat labels in Session Summary', (tester) async {
      await pump(tester);
      expect(find.text('Hands Played'), findsOneWidget);
      expect(find.text('Total Bets'), findsOneWidget);
      expect(find.text('Win Rate'), findsOneWidget);
      expect(find.text('Profit'), findsOneWidget);
    });

    testWidgets('renders Model Insight card', (tester) async {
      await pump(tester);
      expect(find.text('Model Insight'), findsOneWidget);
    });

    testWidgets('renders Bankroll Path card', (tester) async {
      await pump(tester);
      expect(find.text('Bankroll Path'), findsOneWidget);
    });

    testWidgets('renders history filters', (tester) async {
      await pump(tester);
      expect(find.text('Last 20'), findsOneWidget);
      expect(find.text('Last 50'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('All Outcomes'), findsOneWidget);
      // 'Wins'/'Losses' also appear in the session stats summary, so allow ≥1.
      expect(find.text('Wins'), findsAtLeast(1));
      expect(find.text('Losses'), findsAtLeast(1));
      expect(find.text('Pushes'), findsOneWidget);
    });

    testWidgets('renders Banker leads or Player leads text', (tester) async {
      await pump(tester);
      // Initial equal priors → Banker is leading (Banker >= Player → Banker text shown)
      expect(
        find.textContaining('observed shoe model'),
        findsOneWidget,
      );
    });
  });

  group('HistoryScreen with hand history', () {
    testWidgets('shows hand entries when history is non-empty', (tester) async {
      var engine = NovaEngine.create(startingBankroll: 10000);
      engine = engine.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      await pump(tester, engineOverride: engine);
      expect(find.text('No hands match the current filters'), findsNothing);
      expect(find.textContaining('Hand 1'), findsOneWidget);
    });

    testWidgets('shows profit indicator for winning hand', (tester) async {
      var engine = NovaEngine.create(startingBankroll: 10000);
      engine = engine.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      await pump(tester, engineOverride: engine);
      // '+$' also appears in the Recent P&L chip, so allow ≥1 match.
      expect(find.textContaining('+\$'), findsAtLeast(1));
    });
  });

  group('HistoryScreen wide layout', () {
    testWidgets('renders analytics cards on wide surfaces', (tester) async {
      await pumpWide(tester);
      expect(find.text('Recent Form (Last 20)'), findsOneWidget);
      expect(find.text('Bankroll Path'), findsOneWidget);
      expect(find.text('Session Summary'), findsOneWidget);
      expect(find.text('Model Insight'), findsOneWidget);
    });
  });
}

/// Minimal StateNotifier that holds a fixed NovaEngine for testing.
class _FixedNovaEngineNotifier extends NovaEngineNotifier {
  _FixedNovaEngineNotifier(NovaEngine initial) {
    // Override state after the default NovaEngineNotifier() constructor runs.
    state = initial;
  }
}
