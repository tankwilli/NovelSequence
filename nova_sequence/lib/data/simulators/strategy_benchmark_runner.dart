import 'package:nova_sequence/data/simulators/monte_carlo_engine.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/engine/progression_manager.dart';

class StrategyBenchmarkEntry {
  final String name;
  final List<int> progression;
  final SimulationResults results;

  const StrategyBenchmarkEntry({
    required this.name,
    required this.progression,
    required this.results,
  });
}

class BenchmarkScenario {
  final String name;
  final int simulations;
  final int startingBankroll;
  final bool parallel;

  const BenchmarkScenario({
    required this.name,
    required this.simulations,
    required this.startingBankroll,
    required this.parallel,
  });
}

class VariantRank {
  final String name;
  final SimulationResults results;

  const VariantRank({required this.name, required this.results});
}

class StrategyBenchmarkRunner {
  const StrategyBenchmarkRunner();

  static const defaultScenarios = <BenchmarkScenario>[
    BenchmarkScenario(
      name: 'Short Session',
      simulations: 300,
      startingBankroll: 10000,
      parallel: true,
    ),
    BenchmarkScenario(
      name: 'Long Session',
      simulations: 800,
      startingBankroll: 10000,
      parallel: true,
    ),
    BenchmarkScenario(
      name: 'Low Bankroll Stress',
      simulations: 500,
      startingBankroll: 5000,
      parallel: true,
    ),
  ];

  Future<Map<String, SimulationResults>> runVariantBenchmark({
    required int simulations,
    required int startingBankroll,
    required NovaConfig baseConfig,
    required bool parallel,
    int seed = 20260404,
  }) async {
    Future<SimulationResults> runFor(List<int> progression, int offset) {
      final config = baseConfig.copyWith(progression: progression);
      final engine = MonteCarloEngine(
        numSimulations: simulations,
        startingBankroll: startingBankroll,
        config: config,
        seed: seed + offset,
      );

      return engine.runSimulation(
        numSimulations: simulations,
        startingBankroll: startingBankroll,
        config: config,
        parallel: parallel,
      );
    }

    final conservative = await runFor(ProgressionVariants.conservative, 0);
    final standard = await runFor(ProgressionVariants.standard, 1000);
    final aggressive = await runFor(ProgressionVariants.aggressive, 2000);

    return {
      'Conservative': conservative,
      'Standard': standard,
      'Aggressive': aggressive,
    };
  }

  Future<Map<String, Map<String, SimulationResults>>> runScenarioPack({
    required NovaConfig baseConfig,
    List<BenchmarkScenario> scenarios = defaultScenarios,
    int seed = 20260404,
  }) async {
    final pack = <String, Map<String, SimulationResults>>{};

    for (var i = 0; i < scenarios.length; i++) {
      final scenario = scenarios[i];
      final result = await runVariantBenchmark(
        simulations: scenario.simulations,
        startingBankroll: scenario.startingBankroll,
        baseConfig: baseConfig,
        parallel: scenario.parallel,
        seed: seed + (i * 10000),
      );
      pack[scenario.name] = result;
    }

    return pack;
  }

  List<VariantRank> rankVariants(Map<String, SimulationResults> results) {
    final ranks = results.entries
        .map((entry) => VariantRank(name: entry.key, results: entry.value))
        .toList(growable: false);
    ranks.sort((a, b) => b.results.riskAdjustedScore.compareTo(a.results.riskAdjustedScore));
    return ranks;
  }

  String buildScenarioPackReport(Map<String, Map<String, SimulationResults>> pack) {
    final buffer = StringBuffer();
    buffer.writeln('NOVA Sequence Scenario Pack Report');
    buffer.writeln('================================');

    for (final scenario in pack.entries) {
      buffer.writeln('\nScenario: ${scenario.key}');
      final ranked = rankVariants(scenario.value);
      for (final row in ranked) {
        buffer.writeln(
          '- ${row.name}: score=${row.results.riskAdjustedScore.toStringAsFixed(3)}, '
          'avgROI=${(row.results.averageROI * 100).toStringAsFixed(2)}%, '
          'p10=${(row.results.roiP10 * 100).toStringAsFixed(2)}%, '
          'stopLoss=${(row.results.stopLossRate * 100).toStringAsFixed(1)}%',
        );
      }
    }

    return buffer.toString();
  }
}
