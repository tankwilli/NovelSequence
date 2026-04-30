// Widget tests for SimulationScreen

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/screens/simulation_screen.dart';

void main() {
  Widget buildScreen() => const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SimulationScreen()),
        ),
      );

  group('SimulationScreen initial render', () {
    testWidgets('renders Monte Carlo Simulation title', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Monte Carlo Simulation'), findsOneWidget);
    });

    testWidgets('renders Run Simulation button in idle state', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Run Simulation'), findsOneWidget);
    });

    testWidgets('renders Compare Variants action', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Compare Variants'), findsOneWidget);
    });

    testWidgets('renders Run Scenario Pack action', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Run Scenario Pack'), findsOneWidget);
    });

    testWidgets('renders placeholder when no results', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Run a simulation to see results'), findsOneWidget);
    });

    testWidgets('renders Simulations and Starting Bankroll rows', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Simulations'), findsOneWidget);
      expect(find.text('Starting Bankroll'), findsOneWidget);
    });

    testWidgets('renders Parallel Execution switch', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('Parallel Execution'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('Parallel Execution switch is on by default', (tester) async {
      await tester.pumpWidget(buildScreen());
      final sw = tester.widget<Switch>(find.byType(Switch));
      expect(sw.value, isTrue);
    });

    testWidgets('renders active config summary text', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.textContaining('Using active config:'), findsOneWidget);
    });
  });

  group('SimulationScreen interactions', () {
    testWidgets('toggling Parallel Execution changes switch value', (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('changing simulations dropdown updates displayed value',
        (tester) async {
      await tester.pumpWidget(buildScreen());
      // The default value is 1000 — it should be visible in the dropdown button
      expect(find.text('1000'), findsOneWidget);

      // Tap the dropdown to open it
      await tester.tap(find.text('1000').first);
      await tester.pumpAndSettle();

      // Tap 500 in the opened list
      await tester.tap(find.text('500').last);
      await tester.pumpAndSettle();

      expect(find.text('500'), findsOneWidget);
    });

    testWidgets('changing Starting Bankroll dropdown updates displayed value',
        (tester) async {
      await tester.pumpWidget(buildScreen());
      expect(find.text('\$10000'), findsOneWidget);

      await tester.tap(find.text('\$10000').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('\$5000').last);
      await tester.pumpAndSettle();

      expect(find.text('\$5000'), findsOneWidget);
    });
  });

  group('SimulationScreen results', () {
    // Reduce simulations to 100 before running so the test completes quickly.
    Future<void> pumpAndRunSimulation(WidgetTester tester) async {
      await tester.pumpWidget(buildScreen());

      // Switch simulations count to 100 (smallest option)
      await tester.tap(find.text('1000').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('100').last);
      await tester.pumpAndSettle();

      // Tap Run Simulation
      await tester.tap(find.text('Run Simulation'));
      await tester.pump(); // first frame — shows Running...
    }

    testWidgets('button shows Running... while simulation in progress',
        (tester) async {
      await pumpAndRunSimulation(tester);
      expect(find.text('Running...'), findsOneWidget);
      await tester.pumpAndSettle(); // finish async work
    });

    testWidgets('results card shows after simulation completes', (tester) async {
      await pumpAndRunSimulation(tester);
      await tester.pumpAndSettle();

      expect(find.text('Results'), findsOneWidget);
      expect(find.text('Run a simulation to see results'), findsNothing);
    });

    testWidgets('results card shows Total Runs and Total Shoes rows',
        (tester) async {
      await pumpAndRunSimulation(tester);
      await tester.pumpAndSettle();

      expect(find.text('Total Runs'), findsOneWidget);
      expect(find.text('Total Shoes'), findsOneWidget);
    });

    testWidgets('results card shows ROI rows', (tester) async {
      await pumpAndRunSimulation(tester);
      await tester.pumpAndSettle();

      expect(find.text('Average ROI'), findsOneWidget);
      expect(find.text('Median ROI'), findsOneWidget);
      expect(find.text('Max ROI'), findsOneWidget);
      expect(find.text('Min ROI'), findsOneWidget);
    });

    testWidgets('results card shows Win Rate, Stop Loss Rate, Take Profit Rate',
        (tester) async {
      await pumpAndRunSimulation(tester);
      await tester.pumpAndSettle();

      expect(find.text('Win Rate'), findsOneWidget);
      expect(find.text('Stop Loss Rate'), findsOneWidget);
      expect(find.text('Take Profit Rate'), findsOneWidget);
    });

    testWidgets('results card shows drawdown and shoe metrics', (tester) async {
      await pumpAndRunSimulation(tester);
      await tester.pumpAndSettle();

      expect(find.text('Avg Max Drawdown'), findsOneWidget);
      expect(find.text('Hands per Shoe'), findsOneWidget);
      expect(find.text('Sequences per Shoe'), findsOneWidget);
    });
  });
}
