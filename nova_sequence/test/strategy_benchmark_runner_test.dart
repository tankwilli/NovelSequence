import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/data/simulators/monte_carlo_engine.dart';
import 'package:nova_sequence/data/simulators/strategy_benchmark_runner.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';

void main() {
  group('StrategyBenchmarkRunner', () {
    test('returns conservative/standard/aggressive benchmark map', () async {
      const runner = StrategyBenchmarkRunner();

      final results = await runner.runVariantBenchmark(
        simulations: 5,
        startingBankroll: 10000,
        baseConfig: NovaConfig.defaultConfig(),
        parallel: false,
      );

      expect(results.containsKey('Conservative'), isTrue);
      expect(results.containsKey('Standard'), isTrue);
      expect(results.containsKey('Aggressive'), isTrue);
      expect(results['Conservative']!.totalRuns, 5);
      expect(results['Standard']!.totalRuns, 5);
      expect(results['Aggressive']!.totalRuns, 5);
    });

    test('runScenarioPack returns scenario keyed results', () async {
      const runner = StrategyBenchmarkRunner();
      const scenarios = [
        BenchmarkScenario(
          name: 'Quick',
          simulations: 3,
          startingBankroll: 10000,
          parallel: false,
        ),
      ];

      final pack = await runner.runScenarioPack(
        baseConfig: NovaConfig.defaultConfig(),
        scenarios: scenarios,
      );

      expect(pack.containsKey('Quick'), isTrue);
      expect(pack['Quick']!.containsKey('Conservative'), isTrue);
      expect(pack['Quick']!['Standard']!.totalRuns, 3);
    });

    test('rankVariants sorts by riskAdjustedScore descending', () {
      const runner = StrategyBenchmarkRunner();
      final low = SimulationResults.fromRuns(const [
        SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 9000,
          totalHands: 20,
          totalBets: 10,
          wins: 4,
          losses: 6,
          sequenceCompletions: 0,
          maxConsecutiveWins: 1,
          maxConsecutiveLosses: 3,
          maxDrawdown: 1500,
          profit: -1000,
          roi: -0.1,
          hitStopLoss: true,
          hitTakeProfit: false,
          sequenceCompleted: false,
        ),
      ]);
      final high = SimulationResults.fromRuns(const [
        SimulationRunResult(
          startingBankroll: 10000,
          endingBankroll: 11200,
          totalHands: 20,
          totalBets: 10,
          wins: 7,
          losses: 3,
          sequenceCompletions: 1,
          maxConsecutiveWins: 3,
          maxConsecutiveLosses: 1,
          maxDrawdown: 500,
          profit: 1200,
          roi: 0.12,
          hitStopLoss: false,
          hitTakeProfit: true,
          sequenceCompleted: true,
        ),
      ]);

      final ranked = runner.rankVariants({
        'Low': low,
        'High': high,
      });

      expect(ranked.first.name, 'High');
      expect(ranked.last.name, 'Low');
    });

    test('buildScenarioPackReport includes scenario and variant lines', () {
      const runner = StrategyBenchmarkRunner();
      final mock = {
        'Quick': {
          'Standard': SimulationResults.fromRuns(const [
            SimulationRunResult(
              startingBankroll: 10000,
              endingBankroll: 10100,
              totalHands: 20,
              totalBets: 10,
              wins: 6,
              losses: 4,
              sequenceCompletions: 0,
              maxConsecutiveWins: 2,
              maxConsecutiveLosses: 1,
              maxDrawdown: 300,
              profit: 100,
              roi: 0.01,
              hitStopLoss: false,
              hitTakeProfit: false,
              sequenceCompleted: false,
            ),
          ]),
        },
      };

      final report = runner.buildScenarioPackReport(mock);
      expect(report, contains('Scenario: Quick'));
      expect(report, contains('Standard'));
      expect(report, contains('avgROI'));
    });
  });
}
