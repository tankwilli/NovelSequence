// Simulation Screen - Monte Carlo testing

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/data/simulators/monte_carlo_engine.dart';
import 'package:nova_sequence/data/simulators/simulation_snapshot_store.dart';
import 'package:nova_sequence/data/simulators/strategy_benchmark_runner.dart';

class SimulationScreen extends ConsumerStatefulWidget {
  const SimulationScreen({super.key});

  @override
  ConsumerState<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends ConsumerState<SimulationScreen> {
  bool _isRunning = false;
  bool _isComparing = false;
  bool _isScenarioRunning = false;
  SimulationResults? _results;
  Map<String, SimulationResults>? _variantResults;
  Map<String, Map<String, SimulationResults>>? _scenarioPack;
  int _simulations = 1000;
  int _startingBankroll = 10000;
  bool _parallel = true;
  final StrategyBenchmarkRunner _benchmarkRunner = const StrategyBenchmarkRunner();

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(novaEngineProvider);
    final snapshots = ref.watch(simulationSnapshotsProvider);
    final config = engine.config;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        // Configuration Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monte Carlo Simulation',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                
                // Simulations count
                Row(
                  children: [
                    const Expanded(child: Text('Simulations')),
                    DropdownButton<int>(
                      value: _simulations,
                      items: [100, 500, 1000, 5000, 10000]
                          .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                          .toList(),
                      onChanged: (v) => setState(() => _simulations = v ?? 1000),
                    ),
                  ],
                ),
                
                // Starting bankroll
                Row(
                  children: [
                    const Expanded(child: Text('Starting Bankroll')),
                    DropdownButton<int>(
                      value: _startingBankroll,
                      items: [5000, 10000, 25000, 50000, 100000]
                          .map((v) => DropdownMenuItem(value: v, child: Text('\$$v')))
                          .toList(),
                      onChanged: (v) => setState(() => _startingBankroll = v ?? 10000),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Parallel Execution'),
                  subtitle: const Text('Run simulations concurrently for larger batches'),
                  value: _parallel,
                  onChanged: (value) => setState(() => _parallel = value),
                ),
                const Divider(),
                Text(
                  'Using active config: ${config.preferredBet} bet, progression ${config.progression}, stop loss ${(config.stopLossPercentage * 100).toStringAsFixed(0)}%, take profit ${(config.takeProfitPercentage * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                ),
                
                const SizedBox(height: 16),
                
                // Run button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isRunning ? null : _runSimulation,
                    icon: _isRunning 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow),
                    label: Text(_isRunning ? 'Running...' : 'Run Simulation'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isComparing ? null : _compareVariants,
                    icon: _isComparing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.compare_arrows),
                    label: Text(_isComparing ? 'Comparing...' : 'Compare Variants'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isScenarioRunning ? null : _runScenarioPack,
                    icon: _isScenarioRunning
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.fact_check),
                    label: Text(
                      _isScenarioRunning ? 'Running Scenario Pack...' : 'Run Scenario Pack',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Method: each run simulates full session behavior with active stop rules and progression logic. Use this for policy comparison, not guarantee prediction.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
        
        const SizedBox(height: 16),

        if (_variantResults != null) ...[
          _VariantComparisonCard(results: _variantResults!),
          const SizedBox(height: 16),
        ],

        if (_scenarioPack != null) ...[
          _ScenarioPackCard(scenarios: _scenarioPack!),
          const SizedBox(height: 16),
        ],

        if (snapshots.isNotEmpty) ...[
          _SnapshotsCard(
            snapshots: snapshots,
            onClear: () => ref.read(simulationSnapshotsProvider.notifier).clear(),
          ),
          const SizedBox(height: 16),
        ],

        // Results Card
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _results != null
              ? _ResultsCard(
                  key: const ValueKey('results-card'),
                  results: _results!,
                  onSaveSnapshot: () {
                    ref.read(simulationSnapshotsProvider.notifier).addSnapshot(_results!);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Simulation snapshot saved')),
                    );
                  },
                )
              : Card(
                  key: const ValueKey('results-placeholder'),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.analytics_outlined, size: 64, color: Colors.grey.shade600),
                        const SizedBox(height: 16),
                        Text(
                          'Run a simulation to see results',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        ],
      ),
    );
  }

  void _runSimulation() async {
    setState(() {
      _isRunning = true;
      _results = null;
      _variantResults = null;
      _scenarioPack = null;
    });

    try {
      final config = ref.read(novaEngineProvider).config;
      final engine = MonteCarloEngine(
        numSimulations: _simulations,
        startingBankroll: _startingBankroll,
        config: config,
      );

      final results = await engine.runSimulation(
        numSimulations: _simulations,
        startingBankroll: _startingBankroll,
        config: config,
        parallel: _parallel,
      );

      if (!mounted) return;
      setState(() {
        _isRunning = false;
        _results = results;
      });

      ref.read(simulationResultsProvider.notifier).state = results;
    } catch (e) {
      if (!mounted) return;
      setState(() => _isRunning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Simulation failed: $e')),
      );
    }
  }

  Future<void> _compareVariants() async {
    setState(() {
      _isComparing = true;
      _variantResults = null;
      _scenarioPack = null;
    });

    try {
      final base = ref.read(novaEngineProvider).config;
      final results = await _benchmarkRunner.runVariantBenchmark(
        simulations: _simulations,
        startingBankroll: _startingBankroll,
        baseConfig: base,
        parallel: _parallel,
      );

      if (!mounted) return;
      setState(() {
        _isComparing = false;
        _variantResults = results;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isComparing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Comparison failed: $e')),
      );
    }
  }

  Future<void> _runScenarioPack() async {
    setState(() {
      _isScenarioRunning = true;
      _scenarioPack = null;
    });

    try {
      final base = ref.read(novaEngineProvider).config;
      final pack = await _benchmarkRunner.runScenarioPack(baseConfig: base);

      if (!mounted) return;
      setState(() {
        _isScenarioRunning = false;
        _scenarioPack = pack;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScenarioRunning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Scenario pack failed: $e')),
      );
    }
  }
}

class _VariantComparisonCard extends StatelessWidget {
  final Map<String, SimulationResults> results;

  const _VariantComparisonCard({required this.results});

  @override
  Widget build(BuildContext context) {
    final entries = results.entries.toList(growable: false);
    entries.sort((a, b) => b.value.riskAdjustedScore.compareTo(a.value.riskAdjustedScore));
    final best = entries.first;
    final worst = entries.last;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Variant Comparison', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'All variants use the same seed and session settings for fair comparison.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              'Best overall: ${best.key} (score ${best.value.riskAdjustedScore.toStringAsFixed(3)}) | '
              'Weakest overall: ${worst.key} (score ${worst.value.riskAdjustedScore.toStringAsFixed(3)})',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            ...entries.map((entry) {
              final r = entry.value;
              return _VariantRow(
                name: entry.key,
                avgRoi: r.averageROI,
                medianRoi: r.medianROI,
                roiP10: r.roiP10,
                stopLossRate: r.stopLossRate,
                winRate: r.winRate,
                riskAdjustedScore: r.riskAdjustedScore,
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _ScenarioPackCard extends StatelessWidget {
  final Map<String, Map<String, SimulationResults>> scenarios;

  const _ScenarioPackCard({required this.scenarios});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Scenario Pack Results', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    const runner = StrategyBenchmarkRunner();
                    final report = runner.buildScenarioPackReport(scenarios);
                    Clipboard.setData(ClipboardData(text: report));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Scenario report copied')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy Report'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Each scenario runs all progression variants and ranks by risk-adjusted score.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            ...scenarios.entries.map((entry) {
              final rows = entry.value.entries.toList(growable: false)
                ..sort((a, b) => b.value.riskAdjustedScore.compareTo(a.value.riskAdjustedScore));
              final best = rows.first;
              final worst = rows.last;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                        'Best: ${best.key} (${best.value.riskAdjustedScore.toStringAsFixed(3)}) | '
                        'Worst: ${worst.key} (${worst.value.riskAdjustedScore.toStringAsFixed(3)})',
                        style: const TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _VariantRow extends StatelessWidget {
  final String name;
  final double avgRoi;
  final double medianRoi;
  final double roiP10;
  final double stopLossRate;
  final double winRate;
  final double riskAdjustedScore;

  const _VariantRow({
    required this.name,
    required this.avgRoi,
    required this.medianRoi,
    required this.roiP10,
    required this.stopLossRate,
    required this.winRate,
    required this.riskAdjustedScore,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Expanded(child: Text('Avg ${(avgRoi * 100).toStringAsFixed(1)}%')),
          Expanded(child: Text('Med ${(medianRoi * 100).toStringAsFixed(1)}%')),
          Expanded(child: Text('P10 ${(roiP10 * 100).toStringAsFixed(1)}%')),
          Expanded(child: Text('Win ${(winRate * 100).toStringAsFixed(1)}%')),
          Expanded(child: Text('SL ${(stopLossRate * 100).toStringAsFixed(1)}%')),
          Expanded(child: Text('Score ${riskAdjustedScore.toStringAsFixed(3)}')),
        ],
      ),
    );
  }
}

class _ResultsCard extends StatelessWidget {
  final SimulationResults results;
  final VoidCallback? onSaveSnapshot;

  const _ResultsCard({super.key, required this.results, this.onSaveSnapshot});

  @override
  Widget build(BuildContext context) {
    final distribution = _buildDistribution(results);
    final riskScore = _calculateRiskScore(results);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Results',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            if (onSaveSnapshot != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onSaveSnapshot,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save Snapshot'),
                ),
              ),
            const Divider(),
            
            _ResultRow(label: 'Total Runs', value: '${results.totalRuns}'),
            _ResultRow(label: 'Total Shoes', value: '${results.totalShoes}'),
            const SizedBox(height: 8),
            _ResultRow(
              label: 'Average ROI', 
              value: '${(results.averageROI * 100).toStringAsFixed(2)}%',
              highlight: true,
            ),
            _ResultRow(
              label: 'Median ROI', 
              value: '${(results.medianROI * 100).toStringAsFixed(2)}%',
            ),
            _ResultRow(
              label: 'P10 ROI',
              value: '${(results.roiP10 * 100).toStringAsFixed(2)}%',
            ),
            _ResultRow(
              label: 'P90 ROI',
              value: '${(results.roiP90 * 100).toStringAsFixed(2)}%',
            ),
            _ResultRow(label: 'Max ROI', value: '${(results.maxROI * 100).toStringAsFixed(1)}%'),
            _ResultRow(label: 'Min ROI', value: '${(results.minROI * 100).toStringAsFixed(1)}%'),
            _ResultRow(
              label: 'ROI Std Dev',
              value: '${(results.roiStdDev * 100).toStringAsFixed(2)}%',
            ),
            _ResultRow(
              label: 'Downside Deviation',
              value: '${(results.downsideDeviation * 100).toStringAsFixed(2)}%',
            ),
            const SizedBox(height: 8),
            _ResultRow(
              label: 'Win Rate', 
              value: '${(results.winRate * 100).toStringAsFixed(1)}%',
              highlight: results.winRate > 0.5,
            ),
            _ResultRow(
              label: 'Composite Risk Score',
              value: '${(riskScore * 100).toStringAsFixed(0)}/100',
              highlight: riskScore < 0.35,
            ),
            _ResultRow(
              label: 'Stop Loss Rate', 
              value: '${(results.stopLossRate * 100).toStringAsFixed(1)}%',
            ),
            _ResultRow(
              label: 'Take Profit Rate', 
              value: '${(results.takeProfitRate * 100).toStringAsFixed(1)}%',
            ),
            const SizedBox(height: 8),
            _ResultRow(
              label: 'Avg Max Drawdown', 
              value: '\$${results.averageMaxDrawdown.toStringAsFixed(0)}',
            ),
            _ResultRow(
              label: 'Hands per Shoe', 
              value: results.handsPerShoe.toStringAsFixed(1),
            ),
            _ResultRow(
              label: 'Sequences per Shoe', 
              value: results.sequencesPerShoe.toStringAsFixed(2),
            ),
            const SizedBox(height: 16),
            Text(
              'ROI Distribution Snapshot',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...distribution.map((row) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(width: 90, child: Text(row.label, style: const TextStyle(fontSize: 12))),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: row.value,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 36,
                      child: Text('${(row.value * 100).round()}%', style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
            const Text(
              'Interpretation: prioritize lower stop-loss rate and stable mid-range ROI over rare top-end outliers.',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  List<_DistRow> _buildDistribution(SimulationResults results) {
    return [
      _DistRow(label: '< -10%', value: results.roiBucketDeepLoss),
      _DistRow(label: '-10% to 10%', value: results.roiBucketMid),
      _DistRow(label: '> 10%', value: results.roiBucketStrong),
    ];
  }

  double _calculateRiskScore(SimulationResults results) {
    final downside = results.stopLossRate.clamp(0.0, 1.0);
    final volatility = (results.maxROI - results.minROI).abs().clamp(0.0, 2.0) / 2.0;
    final recovery = (1.0 - results.takeProfitRate).clamp(0.0, 1.0);
    return (downside * 0.5) + (volatility * 0.3) + (recovery * 0.2);
  }
}

class _DistRow {
  final String label;
  final double value;

  const _DistRow({required this.label, required this.value});
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _ResultRow({
    required this.label, 
    required this.value, 
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value, 
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: highlight ? Colors.amber : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotsCard extends StatelessWidget {
  final List<SimulationSnapshot> snapshots;
  final VoidCallback onClear;

  const _SnapshotsCard({required this.snapshots, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Saved Snapshots', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                TextButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...snapshots.asMap().entries.map((entry) {
              final index = entry.key;
              final s = entry.value;
              return TweenAnimationBuilder<double>(
                duration: Duration(milliseconds: 180 + (index * 50)),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0, end: 1),
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, (1 - value) * 8),
                      child: child,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Text('#${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Avg ${(s.averageRoi * 100).toStringAsFixed(2)}% | Win ${(s.winRate * 100).toStringAsFixed(1)}% | SL ${(s.stopLossRate * 100).toStringAsFixed(1)}% | Runs ${s.totalRuns}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
