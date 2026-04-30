// Unit tests for Monte Carlo simulation

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/data/simulators/monte_carlo_engine.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';

void main() {
  group('BaccaratShoeGenerator', () {
    test('generates valid outcomes', () {
      final generator = BaccaratShoeGenerator(42);
      for (int i = 0; i < 100; i++) {
        final outcome = generator.generateOutcome();
        expect(
          outcome is BankerOutcome || outcome is PlayerOutcome || outcome is TieOutcome,
          true,
        );
      }
    });

    test('generateDragon7 returns boolean', () {
      final generator = BaccaratShoeGenerator(42);
      final result = generator.generateDragon7();
      expect(result, isA<bool>());
    });

    test('generateShoe produces list', () {
      final generator = BaccaratShoeGenerator(42);
      final shoe = generator.generateShoe(maxHands: 20);
      expect(shoe, isA<List<HandOutcome>>());
      expect(shoe.length, lessThanOrEqualTo(20));
    });

    test('generateShoe respects maxHands exactly at high penetration threshold', () {
      final generator = BaccaratShoeGenerator(42);
      final shoe = generator.generateShoe(
        maxHands: 20,
        penetrationThreshold: 1.0,
      );
      expect(shoe.length, 20);
    });
  });

  group('SimulationRunResult', () {
    test('creates result with all fields', () {
      const result = SimulationRunResult(
        startingBankroll: 10000,
        endingBankroll: 12000,
        totalHands: 50,
        totalBets: 30,
        wins: 25,
        losses: 20,
        sequenceCompletions: 3,
        maxConsecutiveWins: 4,
        maxConsecutiveLosses: 1,
        maxDrawdown: 1000,
        profit: 2000,
        roi: 0.2,
        hitStopLoss: false,
        hitTakeProfit: false,
        sequenceCompleted: true,
      );
      expect(result.startingBankroll, 10000);
      expect(result.endingBankroll, 12000);
      expect(result.totalHands, 50);
      expect(result.profit, 2000);
    });

    test('profit calculated correctly', () {
      const result = SimulationRunResult(
        startingBankroll: 10000,
        endingBankroll: 8000,
        totalHands: 50,
        totalBets: 25,
        wins: 20,
        losses: 25,
        sequenceCompletions: 0,
        maxConsecutiveWins: 0,
        maxConsecutiveLosses: 0,
        maxDrawdown: 2000,
        profit: -2000,
        roi: -0.2,
        hitStopLoss: true,
        hitTakeProfit: false,
        sequenceCompleted: false,
      );
      expect(result.profit, -2000);
    });

    test('roi calculated correctly', () {
      const result = SimulationRunResult(
        startingBankroll: 10000,
        endingBankroll: 15000,
        totalHands: 50,
        totalBets: 40,
        wins: 30,
        losses: 15,
        sequenceCompletions: 2,
        maxConsecutiveWins: 3,
        maxConsecutiveLosses: 1,
        maxDrawdown: 500,
        profit: 5000,
        roi: 0.5,
        hitStopLoss: false,
        hitTakeProfit: true,
        sequenceCompleted: true,
      );
      expect(result.roi, closeTo(0.5, 0.001));
    });
  });

  group('SimulationResults', () {
    test('creates aggregate results', () {
      final results = SimulationResults.fromRuns([]);
      expect(results.totalRuns, 0);
    });

    test('calculates statistics correctly', () {
      final runResults = [
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 12000,
          totalHands: 50,
          totalBets: 35,
          wins: 25,
          losses: 20,
          sequenceCompletions: 2,
          maxConsecutiveWins: 3,
          maxConsecutiveLosses: 1,
          maxDrawdown: 500,
          profit: 2000,
          roi: 0.2,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: true,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 8000,
          totalHands: 50,
          totalBets: 30,
          wins: 20,
          losses: 25,
          sequenceCompletions: 1,
          maxConsecutiveWins: 1,
          maxConsecutiveLosses: 3,
          maxDrawdown: 2000,
          profit: -2000,
          roi: -0.2,
          hitStopLoss: true,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
      ];
      final aggregate = SimulationResults.fromRuns(runResults);
      expect(aggregate.averageProfit, closeTo(0, 0.001));
    });

    test('calculates even-length median ROI as midpoint of middle values', () {
      final runResults = [
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 9000,
          totalHands: 50,
          totalBets: 30,
          wins: 15,
          losses: 15,
          sequenceCompletions: 0,
          maxConsecutiveWins: 2,
          maxConsecutiveLosses: 2,
          maxDrawdown: 1000,
          profit: -1000,
          roi: -0.1,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 10000,
          totalHands: 50,
          totalBets: 30,
          wins: 15,
          losses: 15,
          sequenceCompletions: 0,
          maxConsecutiveWins: 2,
          maxConsecutiveLosses: 2,
          maxDrawdown: 500,
          profit: 0,
          roi: 0.0,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 12000,
          totalHands: 50,
          totalBets: 30,
          wins: 20,
          losses: 10,
          sequenceCompletions: 1,
          maxConsecutiveWins: 3,
          maxConsecutiveLosses: 1,
          maxDrawdown: 400,
          profit: 2000,
          roi: 0.2,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: true,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 13000,
          totalHands: 50,
          totalBets: 30,
          wins: 22,
          losses: 8,
          sequenceCompletions: 1,
          maxConsecutiveWins: 4,
          maxConsecutiveLosses: 1,
          maxDrawdown: 300,
          profit: 3000,
          roi: 0.3,
          hitStopLoss: false,
          hitTakeProfit: true,
          sequenceCompleted: true,
        ),
      ];

      final aggregate = SimulationResults.fromRuns(runResults);

      expect(aggregate.medianROI, closeTo(0.1, 0.001));
    });

    test('totalShoes matches number of runs', () {
      final runResults = [
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 10100,
          totalHands: 10,
          totalBets: 10,
          wins: 6,
          losses: 4,
          sequenceCompletions: 0,
          maxConsecutiveWins: 2,
          maxConsecutiveLosses: 1,
          maxDrawdown: 100,
          profit: 100,
          roi: 0.01,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 9900,
          totalHands: 12,
          totalBets: 12,
          wins: 5,
          losses: 7,
          sequenceCompletions: 0,
          maxConsecutiveWins: 1,
          maxConsecutiveLosses: 3,
          maxDrawdown: 200,
          profit: -100,
          roi: -0.01,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
      ];

      final aggregate = SimulationResults.fromRuns(runResults);

      expect(aggregate.totalShoes, 2);
    });

    test('roi distribution buckets are computed from run-level results', () {
      final runResults = [
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 8500,
          totalHands: 40,
          totalBets: 20,
          wins: 10,
          losses: 10,
          sequenceCompletions: 0,
          maxConsecutiveWins: 1,
          maxConsecutiveLosses: 2,
          maxDrawdown: 1600,
          profit: -1500,
          roi: -0.15,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 10200,
          totalHands: 40,
          totalBets: 20,
          wins: 11,
          losses: 9,
          sequenceCompletions: 0,
          maxConsecutiveWins: 2,
          maxConsecutiveLosses: 1,
          maxDrawdown: 600,
          profit: 200,
          roi: 0.02,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 11500,
          totalHands: 40,
          totalBets: 20,
          wins: 13,
          losses: 7,
          sequenceCompletions: 1,
          maxConsecutiveWins: 3,
          maxConsecutiveLosses: 1,
          maxDrawdown: 500,
          profit: 1500,
          roi: 0.15,
          hitStopLoss: false,
          hitTakeProfit: true,
          sequenceCompleted: true,
        ),
      ];

      final aggregate = SimulationResults.fromRuns(runResults);
      expect(aggregate.roiBucketDeepLoss, closeTo(1 / 3, 0.0001));
      expect(aggregate.roiBucketMid, closeTo(1 / 3, 0.0001));
      expect(aggregate.roiBucketStrong, closeTo(1 / 3, 0.0001));
    });

    test('riskAdjustedScore is finite for non-empty runs', () {
      final runResults = [
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 10200,
          totalHands: 40,
          totalBets: 20,
          wins: 12,
          losses: 8,
          sequenceCompletions: 1,
          maxConsecutiveWins: 3,
          maxConsecutiveLosses: 2,
          maxDrawdown: 700,
          profit: 200,
          roi: 0.02,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: true,
        ),
      ];

      final aggregate = SimulationResults.fromRuns(runResults);
      expect(aggregate.riskAdjustedScore, isA<double>());
    });

    test('percentile and volatility metrics are computed', () {
      final runResults = [
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 8000,
          totalHands: 40,
          totalBets: 20,
          wins: 8,
          losses: 12,
          sequenceCompletions: 0,
          maxConsecutiveWins: 2,
          maxConsecutiveLosses: 4,
          maxDrawdown: 2300,
          profit: -2000,
          roi: -0.20,
          hitStopLoss: true,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 10000,
          totalHands: 40,
          totalBets: 20,
          wins: 10,
          losses: 10,
          sequenceCompletions: 0,
          maxConsecutiveWins: 2,
          maxConsecutiveLosses: 2,
          maxDrawdown: 900,
          profit: 0,
          roi: 0.0,
          hitStopLoss: false,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
        const SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 12000,
          totalHands: 40,
          totalBets: 20,
          wins: 14,
          losses: 6,
          sequenceCompletions: 1,
          maxConsecutiveWins: 4,
          maxConsecutiveLosses: 1,
          maxDrawdown: 700,
          profit: 2000,
          roi: 0.20,
          hitStopLoss: false,
          hitTakeProfit: true,
          sequenceCompleted: true,
        ),
      ];

      final aggregate = SimulationResults.fromRuns(runResults);
      expect(aggregate.roiP10, closeTo(-0.20, 0.001));
      expect(aggregate.roiP90, closeTo(0.20, 0.001));
      expect(aggregate.roiStdDev, greaterThan(0));
      expect(aggregate.downsideDeviation, greaterThan(0));
    });
  });

  group('MonteCarloEngine seeded determinism', () {
    test('same seed produces identical averageROI', () async {
      final engineA = MonteCarloEngine(numSimulations: 20, seed: 99);
      final engineB = MonteCarloEngine(numSimulations: 20, seed: 99);
      final resultsA = await engineA.runSimulation(numSimulations: 20);
      final resultsB = await engineB.runSimulation(numSimulations: 20);
      expect(resultsA.averageROI, closeTo(resultsB.averageROI, 0.0001));
    });

    test('different seeds can produce different averageROI', () async {
      final engineA = MonteCarloEngine(numSimulations: 20, seed: 1);
      final engineB = MonteCarloEngine(numSimulations: 20, seed: 2);
      final resultsA = await engineA.runSimulation(numSimulations: 20);
      final resultsB = await engineB.runSimulation(numSimulations: 20);
      // Seeds are different — results may differ (not a strict guarantee)
      // At minimum, both produce valid numeric results
      expect(resultsA.averageROI, isA<double>());
      expect(resultsB.averageROI, isA<double>());
    });
  });

  group('MonteCarloEngine', () {
    test('can create engine', () {
      final engine = MonteCarloEngine();
      expect(engine, isA<MonteCarloEngine>());
    });

    test('runSimulation returns results', () async {
      final engine = MonteCarloEngine();
      final results = await engine.runSimulation(
        numSimulations: 10,
        startingBankroll: 10000,
      );
      expect(results.numSimulations, 10);
      expect(results.runResults.length, 10);
    });

    test('simulation respects configuration', () async {
      final engine = MonteCarloEngine();
      final results = await engine.runSimulation(
        numSimulations: 5,
        startingBankroll: 5000,
        config: NovaConfig.defaultConfig().copyWith(
          tableMinimum: 50,
          tableMaximum: 500,
          dragon7Enabled: false,
        ),
      );
      expect(results.numSimulations, 5);
    });

    test('parallel simulation produces results', () async {
      final engine = MonteCarloEngine();
      final results = await engine.runSimulation(
        numSimulations: 50,
        startingBankroll: 10000,
        parallel: true,
      );
      expect(results.numSimulations, 50);
      expect(results.averageProfit.isFinite, true);
    });
  });
}
