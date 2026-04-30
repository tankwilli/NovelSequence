// Monte Carlo simulation engine for NOVA Sequence

import 'dart:math' as math;
import 'package:nova_sequence/core/constants/game_constants.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/engine/nova_engine.dart';

// =============================================================================
// SHOE GENERATOR
// =============================================================================

/// Generate a random baccarat shoe outcome
class BaccaratShoeGenerator {
  final math.Random _random;
  
  BaccaratShoeGenerator([int? seed])
    : _random = math.Random(seed);

  /// Generate next hand outcome
  HandOutcome generateOutcome({bool includeDragon7 = false}) {
    final value = _random.nextDouble();

    if (includeDragon7 && value < GameConstants.dragon7Frequency) {
      return const Dragon7Outcome();
    }

    if (value < GameConstants.bankerProbability) {
      return const BankerOutcome();
    } else if (value < GameConstants.bankerProbability + GameConstants.playerProbability) {
      return const PlayerOutcome();
    } else {
      return const TieOutcome();
    }
  }

  /// Generate Dragon 7 (rare)
  bool generateDragon7() {
    return _random.nextDouble() < GameConstants.dragon7Frequency;
  }

  /// Generate a complete shoe of outcomes
  List<HandOutcome> generateShoe({
    int maxHands = 70,
    double penetrationThreshold = 0.70,
    bool includeDragon7 = false,
  }) {
    final outcomes = <HandOutcome>[];
    var cardsUsed = 0;
    var handsPlayed = 0;
    
    while (handsPlayed < maxHands && (cardsUsed / GameConstants.totalCards) < penetrationThreshold) {
      outcomes.add(generateOutcome(includeDragon7: includeDragon7));
      cardsUsed += 4;
      handsPlayed += 1;
    }
    
    return outcomes;
  }
}

// =============================================================================
// SIMULATION RESULT
// =============================================================================

/// Results from a single simulation run
class SimulationRunResult {
  final int startingBankroll;
  final int endingBankroll;
  final int totalHands;
  final int totalBets;
  final int wins;
  final int losses;
  final int sequenceCompletions;
  final int maxConsecutiveWins;
  final int maxConsecutiveLosses;
  final int maxDrawdown;
  final int profit;
  final double roi;
  final bool hitStopLoss;
  final bool hitTakeProfit;
  final bool sequenceCompleted;

  const SimulationRunResult({
    required this.startingBankroll,
    required this.endingBankroll,
    required this.totalHands,
    required this.totalBets,
    required this.wins,
    required this.losses,
    required this.sequenceCompletions,
    required this.maxConsecutiveWins,
    required this.maxConsecutiveLosses,
    required this.maxDrawdown,
    required this.profit,
    required this.roi,
    required this.hitStopLoss,
    required this.hitTakeProfit,
    required this.sequenceCompleted,
  });
}

// =============================================================================

/// Aggregated simulation results
class SimulationResults {
  final int totalRuns;
  final int totalShoes;
  final List<SimulationRunResult> runs;
  final double averageROI;
  final double medianROI;
  final double maxROI;
  final double minROI;
  final double averageMaxDrawdown;
  final double winRate;
  final double stopLossRate;
  final double takeProfitRate;
  final double handsPerShoe;
  final double sequencesPerShoe;

  const SimulationResults({
    required this.totalRuns,
    required this.totalShoes,
    required this.runs,
    required this.averageROI,
    required this.medianROI,
    required this.maxROI,
    required this.minROI,
    required this.averageMaxDrawdown,
    required this.winRate,
    required this.stopLossRate,
    required this.takeProfitRate,
    required this.handsPerShoe,
    required this.sequencesPerShoe,
  });

  /// Backwards-compatibility aliases/tests convenience
  int get numSimulations => totalRuns;
  List<SimulationRunResult> get runResults => runs;

  double get averageProfit => runs.isNotEmpty
      ? runs.map((r) => r.profit).reduce((a, b) => a + b) / runs.length
      : 0.0;

  double get roiStdDev {
    if (runs.isEmpty) return 0.0;
    final mean = averageROI;
    final variance = runs
            .map((r) => math.pow(r.roi - mean, 2).toDouble())
            .reduce((a, b) => a + b) /
        runs.length;
    return math.sqrt(variance);
  }

  double get roiP10 {
    if (runs.isEmpty) return 0.0;
    final sorted = runs.map((r) => r.roi).toList()..sort();
    final index = ((sorted.length - 1) * 0.10).round();
    return sorted[index];
  }

  double get roiP90 {
    if (runs.isEmpty) return 0.0;
    final sorted = runs.map((r) => r.roi).toList()..sort();
    final index = ((sorted.length - 1) * 0.90).round();
    return sorted[index];
  }

  double get downsideDeviation {
    if (runs.isEmpty) return 0.0;
    final negatives = runs.where((r) => r.roi < 0).map((r) => r.roi).toList();
    if (negatives.isEmpty) return 0.0;
    final downsideVariance = negatives
            .map((roi) => math.pow(roi, 2).toDouble())
            .reduce((a, b) => a + b) /
        negatives.length;
    return math.sqrt(downsideVariance);
  }

  /// Higher is better. Balances return against volatility and stop-loss frequency.
  double get riskAdjustedScore {
    final roiCenter = averageROI.clamp(-1.0, 1.0);
    final volatility = roiStdDev.clamp(0.0, 1.0);
    final downside = stopLossRate.clamp(0.0, 1.0);
    final score = (roiCenter * 0.60) - (volatility * 0.25) - (downside * 0.15);
    return score;
  }

  /// Fraction of runs whose ROI is below -10%.
  double get roiBucketDeepLoss {
    if (runs.isEmpty) return 0.0;
    final count = runs.where((r) => r.roi < -0.10).length;
    return count / runs.length;
  }

  /// Fraction of runs whose ROI is between -10% and +10% (inclusive).
  double get roiBucketMid {
    if (runs.isEmpty) return 0.0;
    final count = runs.where((r) => r.roi >= -0.10 && r.roi <= 0.10).length;
    return count / runs.length;
  }

  /// Fraction of runs whose ROI is above +10%.
  double get roiBucketStrong {
    if (runs.isEmpty) return 0.0;
    final count = runs.where((r) => r.roi > 0.10).length;
    return count / runs.length;
  }

  /// Create results from run data
  factory SimulationResults.fromRuns(List<SimulationRunResult> runs) {
    if (runs.isEmpty) {
      return const SimulationResults(
        totalRuns: 0,
        totalShoes: 0,
        runs: [],
        averageROI: 0.0,
        medianROI: 0.0,
        maxROI: 0.0,
        minROI: 0.0,
        averageMaxDrawdown: 0.0,
        winRate: 0.0,
        stopLossRate: 0.0,
        takeProfitRate: 0.0,
        handsPerShoe: 0.0,
        sequencesPerShoe: 0.0,
      );
    }

    final rois = runs.map((r) => r.roi).toList()..sort();
    final avgRoi = rois.reduce((a, b) => a + b) / rois.length;
    final medianRoi = rois.length.isOdd
        ? rois[rois.length ~/ 2]
        : (rois[(rois.length ~/ 2) - 1] + rois[rois.length ~/ 2]) / 2;
    final maxRoi = rois.last;
    final minRoi = rois.first;
    
    final drawdowns = runs.map((r) => r.maxDrawdown);
    final avgDrawdown = drawdowns.reduce((a, b) => a + b) / drawdowns.length;
    
    final winningSessions = runs.where((r) => r.profit > 0).length;
    final stopLossHits = runs.where((r) => r.hitStopLoss).length;
    final takeProfitHits = runs.where((r) => r.hitTakeProfit).length;
    
    final totalHands = runs.fold(0, (sum, r) => sum + r.totalHands);
    final totalSequences = runs.fold(0, (sum, r) => sum + r.sequenceCompletions);
    
    return SimulationResults(
      totalRuns: runs.length,
      totalShoes: runs.length,
      runs: runs,
      averageROI: avgRoi,
      medianROI: medianRoi,
      maxROI: maxRoi,
      minROI: minRoi,
      averageMaxDrawdown: avgDrawdown,
      winRate: winningSessions / runs.length,
      stopLossRate: stopLossHits / runs.length,
      takeProfitRate: takeProfitHits / runs.length,
      handsPerShoe: runs.isNotEmpty ? totalHands / runs.length : 0,
      sequencesPerShoe: runs.isNotEmpty ? totalSequences / runs.length : 0,
    );
  }
}

// =============================================================================
// MONTE CARLO ENGINE
// =============================================================================

/// Monte Carlo simulation engine
class MonteCarloEngine {
  final int numSimulations;
  final int startingBankroll;
  final NovaConfig config;
  final int? seed;

  MonteCarloEngine({
    this.numSimulations = 1000,
    this.startingBankroll = 10000,
    NovaConfig? config,
    this.seed,
  }) : config = config ?? NovaConfig.defaultConfig();

  /// Run all simulations
  SimulationResults run() {
    final runs = <SimulationRunResult>[];
    
    for (var i = 0; i < numSimulations; i++) {
      final runResult = _runSingleSimulation(seed: seed != null ? seed! + i : null);
      runs.add(runResult);
    }
    
    return SimulationResults.fromRuns(runs);
  }

  /// Async-run simulations with optional parallel execution and overrides.
  Future<SimulationResults> runSimulation({
    int? numSimulations,
    int? startingBankroll,
    NovaConfig? config,
    bool parallel = false,
  }) async {
    final simulations = numSimulations ?? this.numSimulations;
    final sb = startingBankroll ?? this.startingBankroll;
    final cfg = config ?? this.config;

    if (!parallel) {
      final engine = MonteCarloEngine(
        numSimulations: simulations,
        startingBankroll: sb,
        config: cfg,
        seed: seed,
      );
      return engine.run();
    }

    // Parallel: run multiple isolates asynchronously (simple Future-based parallelism)
    // Batch into at most 16 futures (matches logical core count) to avoid
    // spawning thousands of microtask closures for large simulation counts.
    final batchCount = simulations < 16 ? simulations : 16;
    final baseSize = simulations ~/ batchCount;
    final remainder = simulations % batchCount;

    var offset = 0;
    final futures = List<Future<SimulationResults>>.generate(batchCount, (i) {
      final thisBatch = baseSize + (i < remainder ? 1 : 0);
      final batchOffset = offset;
      offset += thisBatch;
      return Future(() {
        final e = MonteCarloEngine(
          numSimulations: thisBatch,
          startingBankroll: sb,
          config: cfg,
          seed: seed != null ? seed! + batchOffset : null,
        );
        return e.run();
      });
    });

    final parts = await Future.wait(futures);
    final allRuns = parts.expand((p) => p.runs).toList();
    return SimulationResults.fromRuns(allRuns);
  }

  /// Run a single simulation through the engine
  SimulationRunResult _runSingleSimulation({int? seed}) {
    final generator = BaccaratShoeGenerator(seed);
    var engine = NovaEngine.create(
      startingBankroll: startingBankroll,
      config: config,
    );
    
    var maxConsecutiveWins = 0;
    var maxConsecutiveLosses = 0;
    var maxDrawdown = 0;
    var peakBankroll = startingBankroll;
    
    // Run shoe
    final outcomes = generator.generateShoe(includeDragon7: true);
    
    for (final outcome in outcomes) {
      final decision = engine.getDecision();
      
      if (decision.shouldBet && decision.betAmount != null) {
        engine = engine.processHand(
          outcome: outcome,
          didBet: true,
          betAmount: decision.betAmount!,
          isDragon7Bet: decision.dragon7BetAmount != null,
        );
        
        if (engine.progression.consecutiveWins > maxConsecutiveWins) {
          maxConsecutiveWins = engine.progression.consecutiveWins;
        }
        if (engine.progression.consecutiveLosses > maxConsecutiveLosses) {
          maxConsecutiveLosses = engine.progression.consecutiveLosses;
        }
      } else {
        final hardStop = switch (decision.reason) {
          StopReason.emergencyStop ||
          StopReason.sessionHandLimit ||
          StopReason.sessionTimeLimit ||
          StopReason.takeProfit ||
          StopReason.consecutiveLosses ||
          StopReason.penetration ||
          StopReason.paused ||
          StopReason.tilt ||
          StopReason.noBet => true,
          StopReason.noSignal || StopReason.softStop || null => false,
        };

        if (hardStop) {
          break;
        }

        // Advance model state and hand counters even when we skip betting,
        // so signal gating can recover as new outcomes arrive.
        engine = engine.processHand(
          outcome: outcome,
          didBet: false,
          betAmount: 0,
          isDragon7Bet: false,
        );
      }
      
      // Track drawdown
      if (engine.session.currentBankroll > peakBankroll) {
        peakBankroll = engine.session.currentBankroll;
      }
      final drawdown = peakBankroll - engine.session.currentBankroll;
      if (drawdown > maxDrawdown) {
        maxDrawdown = drawdown;
      }
      
      // Check stop conditions
      if (engine.session.shouldStopForConfig(config)) break;
      if (engine.session.shouldTakeProfitForConfig(config)) break;
    }
    
    final finalBankroll = engine.session.currentBankroll;
    final profit = finalBankroll - startingBankroll;
    final roi = startingBankroll > 0 ? profit / startingBankroll : 0.0;
    
    return SimulationRunResult(
      startingBankroll: startingBankroll,
      endingBankroll: finalBankroll,
      totalHands: engine.session.handsPlayed,
      totalBets: engine.session.totalBets,
      wins: engine.session.totalWins,
      losses: engine.session.totalLosses,
      sequenceCompletions: engine.session.sequenceCompletions,
      maxConsecutiveWins: maxConsecutiveWins,
      maxConsecutiveLosses: maxConsecutiveLosses,
      maxDrawdown: maxDrawdown,
      profit: profit,
      roi: roi,
      hitStopLoss: engine.session.hasReachedStopLoss(config),
      hitTakeProfit: engine.session.shouldTakeProfitForConfig(config),
      sequenceCompleted: engine.session.sequenceCompletions > 0,
    );
  }
}
