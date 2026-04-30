// Core NOVA Sequence Engine
// Pure functional state management with immutable updates

import 'dart:math' as math;

import 'package:nova_sequence/core/constants/game_constants.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/domain/trackers/bayesian_tracker.dart';
import 'package:nova_sequence/domain/trackers/dragon7_counter.dart';
import 'package:nova_sequence/domain/functions/pure_functions.dart';
import 'package:nova_sequence/engine/progression_manager.dart';

// =============================================================================
// NOVA SEQUENCE ENGINE - State Management
// =============================================================================

/// The core NOVA Sequence engine
/// Immutable - all operations return new state
class NovaEngine {
  /// Current configuration
  final NovaConfig config;
  
  /// Session state
  final SessionState session;
  
  /// Progression manager
  final ProgressionManager progression;
  
  /// Bayesian trackers for outcomes
  final BayesianTracker bankerTracker;
  final BayesianTracker playerTracker;
  
  /// Dragon 7 card counter
  final Dragon7CardCounter dragonCounter;
  
  /// Hand history
  final List<HandResult> handHistory;

  const NovaEngine({
    required this.config,
    required this.session,
    required this.progression,
    required this.bankerTracker,
    required this.playerTracker,
    required this.dragonCounter,
    this.handHistory = const [],
  });

  /// Create engine with default configuration
  factory NovaEngine.create({
    required int startingBankroll,
    NovaConfig? config,
  }) {
    final cfg = config ?? NovaConfig.defaultConfig();
    
    return NovaEngine(
      config: cfg,
      session: SessionState.initial(startingBankroll: startingBankroll),
      progression: ProgressionManager.initial(),
      bankerTracker: const BayesianTracker(),
      playerTracker: const BayesianTracker(),
      dragonCounter: const Dragon7CardCounter(),
      handHistory: const [],
    );
  }

  // ===========================================================================
  // BET CALCULATION
  // ===========================================================================

  /// Calculate current bet amount
  int get currentBetAmount {
    final maxAllowedBet = session.tableSafeMaximum(config);

    return progression.calculateBetAmount(
      unitSize: session.unitSizeForConfig(config),
      tableMinimum: config.tableMinimum,
      tableMaximum: math.max(config.tableMinimum, maxAllowedBet),
    );
  }

  /// Get Dragon 7 bet amount (if enabled)
  int? get dragon7BetAmount {
    if (!config.dragon7Enabled) return null;
    
    final decision = dragonCounter.getBetDecision(
      unitSize: session.unitSize,
      tableMin: config.tableMinimum,
      tableMax: config.tableMaximum,
      minBetThreshold: config.dragon7MinCount,
    );
    
    return decision.betAmount;
  }

  double get currentPenetration {
    if (dragonCounter.cardsSeen > 0) {
      return dragonCounter.penetration;
    }

    final estimatedCardsSeen = handHistory.length * 4;
    final rawPenetration = estimatedCardsSeen / GameConstants.totalCards;
    return rawPenetration.clamp(0.0, 1.0);
  }

  // ===========================================================================
  // BETTING DECISION - Main Entry Point
  // ===========================================================================

  /// Get current betting decision
  BettingDecision getDecision() {
    // Check stop conditions
    if (session.hasReachedStopLoss(config)) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.emergencyStop,
      );
    }

    if (session.hasReachedHandLimit(config)) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.sessionHandLimit,
      );
    }

    if (session.hasReachedTimeLimit(config)) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.sessionTimeLimit,
      );
    }

    if (session.shouldTakeProfitForConfig(config)) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.takeProfit,
      );
    }

    if (progression.shouldStopAfterLosses(config.maxConsecutiveLosses)) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.consecutiveLosses,
      );
    }

    if (currentPenetration >= GameConstants.penetrationThreshold) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.penetration,
      );
    }

    if (session.isPaused) {
      return BettingDecision(
        shouldBet: false,
        reason: StopReason.paused,
        pauseReason: session.pauseReason,
      );
    }

    if (session.currentBankroll < config.tableMinimum) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.noBet,
      );
    }

    // Require a minimal quality signal once enough table texture is available.
    if (session.handsPlayed >= 6 && !_hasPlayableSignal()) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.noSignal,
      );
    }

    // Check tilt — use at most the last 20 hands for recency and performance
    final recentWindow = handHistory.length > 20
        ? handHistory.sublist(handHistory.length - 20)
        : handHistory;
    final tilt = detectTiltFromHistory(recentWindow);
    if (tilt.isTilted) {
      return const BettingDecision(
        shouldBet: false,
        reason: StopReason.tilt,
      );
    }

    // Proceed with bet
    return BettingDecision(
      shouldBet: true,
      reason: null,
      betAmount: currentBetAmount,
      dragon7BetAmount: dragon7BetAmount,
      sequenceStep: progression.sequenceStep,
      progressionMultiplier: progression.currentMultiplier,
    );
  }

  // ===========================================================================
  // RESULT PROCESSING - State Updates
  // ===========================================================================

  /// Process a hand result and return new engine state
  NovaEngine processHand({
    required HandOutcome outcome,
    required bool didBet,
    required int betAmount,
    bool isDragon7Bet = false,
  }) {
    // === EZ (no-commission) Baccarat profit calculation ===
    int mainProfit = 0;
    int? profit;
    var newBankroll = session.currentBankroll;
    final dragon7Stake = isDragon7Bet ? dragon7BetAmount : null;

    if (didBet && betAmount > 0) {
      if (outcome is Dragon7Outcome) {
        mainProfit = config.preferredBet == 'Banker' ? 0 : -betAmount;
      } else if (outcome is TieOutcome) {
        mainProfit = 0;
      } else {
        final mainBetWins =
            (outcome is BankerOutcome && config.preferredBet == 'Banker') ||
            (outcome is PlayerOutcome && config.preferredBet == 'Player');
        mainProfit = mainBetWins ? betAmount : -betAmount;
      }

      var sideProfit = 0;
      if (dragon7Stake != null && dragon7Stake > 0) {
        sideProfit = outcome is Dragon7Outcome
            ? (dragon7Stake * const Dragon7Outcome().payoutOdds).round()
            : -dragon7Stake;
      }

      profit = mainProfit + sideProfit;
      newBankroll += profit;
    }

    // Progression tracks main bet outcome only
    var newProgression = progression;
    if (didBet && betAmount > 0) {
      if (mainProfit > 0) {
        newProgression = progression.processWin();
      } else if (mainProfit < 0) {
        newProgression = progression.processLoss();
      } else {
        newProgression = progression.processTie();
      }
    }

    // Update session
    final newSession = session.copyWith(
      currentBankroll: newBankroll,
      handsPlayed: session.handsPlayed + 1,
      sequenceStep: newProgression.sequenceStep,
      consecutiveWins: newProgression.consecutiveWins,
      consecutiveLosses: newProgression.consecutiveLosses,
      totalBets: didBet && betAmount > 0 ? session.totalBets + 1 : session.totalBets,
      totalWins: (didBet && betAmount > 0 && profit != null && profit > 0)
          ? session.totalWins + 1
          : session.totalWins,
      totalLosses: (didBet && betAmount > 0 && profit != null && profit < 0)
          ? session.totalLosses + 1
          : session.totalLosses,
      sequenceCompletions: newProgression.completions > progression.completions
          ? session.sequenceCompletions + 1
          : session.sequenceCompletions,
      profit: session.profit + (profit ?? 0),
      lastBetTime: didBet && betAmount > 0 ? DateTime.now() : session.lastBetTime,
    );

    // Build hand result
    final handResult = HandResult(
      handNumber: session.handsPlayed + 1,
      outcome: outcome,
      didBet: didBet,
      betAmount: betAmount,
      dragon7BetAmount: isDragon7Bet ? dragon7BetAmount : null,
      dragon7Hit: outcome is Dragon7Outcome,
      profit: profit,
      sequenceStepAfter: newProgression.sequenceStep,
      bankrollAfter: newBankroll,
    );

    // Update Bayesian trackers
    final newBankerTracker = (outcome is BankerOutcome || outcome is Dragon7Outcome)
        ? bankerTracker.copyWithWin()
        : (outcome is TieOutcome ? bankerTracker : bankerTracker.copyWithLoss());
    final newPlayerTracker = outcome is PlayerOutcome
        ? playerTracker.copyWithWin()
        : (outcome is TieOutcome ? playerTracker : playerTracker.copyWithLoss());

    // Trim history to avoid unbounded memory growth in long sessions.
    const maxHandHistory = 500;
    final newHistory = [...handHistory, handResult];
    final trimmedHistory = newHistory.length > maxHandHistory
        ? newHistory.sublist(newHistory.length - maxHandHistory)
        : newHistory;

    return NovaEngine(
      config: config,
      session: newSession,
      progression: newProgression,
      bankerTracker: newBankerTracker,
      playerTracker: newPlayerTracker,
      dragonCounter: dragonCounter,
      handHistory: trimmedHistory,
    );
  }

  /// Update the dragon card counter with observed card values
  NovaEngine seeCards(List<int> cards) {
    return NovaEngine(
      config: config,
      session: session,
      progression: progression,
      bankerTracker: bankerTracker,
      playerTracker: playerTracker,
      dragonCounter: dragonCounter.seeCards(cards),
      handHistory: handHistory,
    );
  }

  /// Reset for new session
  NovaEngine resetSession() {
    return NovaEngine(
      config: config,
      session: SessionState.initial(startingBankroll: session.startingBankroll),
      progression: ProgressionManager.initial(),
      bankerTracker: const BayesianTracker(),
      playerTracker: const BayesianTracker(),
      dragonCounter: const Dragon7CardCounter(),
      handHistory: const [],
    );
  }

  /// Reset for new shoe
  NovaEngine resetShoe() {
    return NovaEngine(
      config: config,
      session: session,
      progression: progression,
      bankerTracker: bankerTracker,
      playerTracker: playerTracker,
      dragonCounter: dragonCounter.reset(),
      handHistory: handHistory,
    );
  }

  /// Update configuration
  NovaEngine updateConfig(NovaConfig newConfig) {
    final maxStep = newConfig.progression.length - 1;
    final safeStep = session.sequenceStep.clamp(0, maxStep).toInt();

    return NovaEngine(
      config: newConfig,
      session: session.copyWith(sequenceStep: safeStep),
      progression: progression.withSequence(newConfig.progression),
      bankerTracker: bankerTracker,
      playerTracker: playerTracker,
      dragonCounter: dragonCounter,
      handHistory: handHistory,
    );
  }

  NovaEngine pauseSession([String reason = 'Manual pause']) {
    return NovaEngine(
      config: config,
      session: session.copyWith(
        isPaused: true,
        pauseReason: reason,
      ),
      progression: progression,
      bankerTracker: bankerTracker,
      playerTracker: playerTracker,
      dragonCounter: dragonCounter,
      handHistory: handHistory,
    );
  }

  NovaEngine resumeSession() {
    return NovaEngine(
      config: config,
      session: session.copyWith(
        isPaused: false,
        pauseReason: null,
      ),
      progression: progression,
      bankerTracker: bankerTracker,
      playerTracker: playerTracker,
      dragonCounter: dragonCounter,
      handHistory: handHistory,
    );
  }

  // ===========================================================================
  // UTILITY METHODS
  // ===========================================================================

  /// Get statistics for current session
  SessionStats getStats() {
    final totalStaked = handHistory
        .where((h) => h.didBet)
        .fold<int>(0, (sum, hand) => sum + hand.totalStake);
    final avgBetSize = session.totalBets > 0 && totalStaked > 0
      ? totalStaked / session.totalBets
      : 0.0;

    return SessionStats(
      totalHands: session.handsPlayed,
      totalBets: session.totalBets,
      wins: session.totalWins,
      losses: session.totalLosses,
      winRate: session.totalBets > 0 
        ? session.totalWins / session.totalBets 
        : 0.0,
      sequenceCompletions: session.sequenceCompletions,
      currentStreak: progression.consecutiveWins,
      maxLossStreak: progression.consecutiveLosses,
      profit: session.profit,
      roi: session.profit / session.startingBankroll,
      avgBetSize: avgBetSize,
      bankerProbability: bankerTracker.probability,
      playerProbability: playerTracker.probability,
      sessionDuration: session.elapsedDuration,
      isPaused: session.isPaused,
    );
  }

  /// Check if current game state has a playable signal.
  ///
  /// Combines two scoring components:
  /// 1. trendScore (60% weight): Recent hand outcomes alignment with preferred bet
  ///    - High if recent hands favor the preferred bet outcome
  ///    - Low if they oppose the preferred bet outcome
  /// 2. modelScore (40% weight): Bayesian tracker probability differential
  ///    - For Banker bet: bankerTracker.probability - playerTracker.probability
  ///    - For Player bet: playerTracker.probability - bankerTracker.probability
  ///
  /// Returns true if combined signal >= minSignalStrength threshold.
  /// Returns true if insufficient hands (< 4 decisive) to avoid early-session blocking.
  bool _hasPlayableSignal() {
    final recent = handHistory.length > 12
        ? handHistory.sublist(handHistory.length - 12)
        : handHistory;

    // Filter out ties as they don't signal preference
    final decisiveHands = recent
        .where((h) => h.outcome is! TieOutcome)
        .toList(growable: false);

    // Early-session gate: allow betting until we have sufficient data
    if (decisiveHands.length < 4) {
      return true;
    }

    final prefersBanker = config.preferredBet == 'Banker';
    var aligned = 0;
    var opposed = 0;

    // Count recent hands aligned vs. opposed to preferred bet
    for (final hand in decisiveHands) {
      final outcome = hand.outcome;
      final isAligned = prefersBanker
          ? (outcome is BankerOutcome || outcome is Dragon7Outcome)
          : outcome is PlayerOutcome;
      if (isAligned) {
        aligned++;
      } else {
        opposed++;
      }
    }

    // Recent trend: normalized alignment difference
    final trendScore = (aligned - opposed) / decisiveHands.length;

    // Model-based probability differential from Bayesian trackers
    final modelScore = prefersBanker
        ? bankerTracker.probability - playerTracker.probability
        : playerTracker.probability - bankerTracker.probability;

    // Combined signal: 60% recent trend, 40% statistical model
    final combined = (trendScore * 0.6) + (modelScore * 0.4);
    return combined >= config.minSignalStrength;
  }
}

// =============================================================================
// BETTING DECISION RESULT
// =============================================================================

/// Reason for not betting
enum StopReason {
  emergencyStop,
  softStop,
  takeProfit,
  sessionHandLimit,
  sessionTimeLimit,
  consecutiveLosses,
  penetration,
  paused,
  tilt,
  noSignal,
  noBet,
}

/// Betting decision result
class BettingDecision {
  final bool shouldBet;
  final StopReason? reason;
  final String? pauseReason;
  final int? betAmount;
  final int? dragon7BetAmount;
  final int? sequenceStep;
  final int? progressionMultiplier;

  const BettingDecision({
    required this.shouldBet,
    this.reason,
    this.pauseReason,
    this.betAmount,
    this.dragon7BetAmount,
    this.sequenceStep,
    this.progressionMultiplier,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BettingDecision &&
          shouldBet == other.shouldBet &&
          reason == other.reason &&
          pauseReason == other.pauseReason &&
          betAmount == other.betAmount &&
          dragon7BetAmount == other.dragon7BetAmount &&
          sequenceStep == other.sequenceStep &&
          progressionMultiplier == other.progressionMultiplier;

  @override
  int get hashCode => Object.hash(
        shouldBet,
        reason,
        pauseReason,
        betAmount,
        dragon7BetAmount,
        sequenceStep,
        progressionMultiplier,
      );
}

// =============================================================================
// SESSION STATISTICS
// =============================================================================

/// Session statistics
class SessionStats {
  final int totalHands;
  final int totalBets;
  final int wins;
  final int losses;
  final double winRate;
  final int sequenceCompletions;
  final int currentStreak;
  final int maxLossStreak;
  final int profit;
  final double roi;
  final double avgBetSize;
  final double bankerProbability;
  final double playerProbability;
  final Duration sessionDuration;
  final bool isPaused;

  const SessionStats({
    required this.totalHands,
    required this.totalBets,
    required this.wins,
    required this.losses,
    required this.winRate,
    required this.sequenceCompletions,
    required this.currentStreak,
    required this.maxLossStreak,
    required this.profit,
    required this.roi,
    required this.avgBetSize,
    required this.bankerProbability,
    required this.playerProbability,
    required this.sessionDuration,
    required this.isPaused,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionStats &&
          totalHands == other.totalHands &&
          totalBets == other.totalBets &&
          wins == other.wins &&
          losses == other.losses &&
          winRate == other.winRate &&
          sequenceCompletions == other.sequenceCompletions &&
          currentStreak == other.currentStreak &&
          maxLossStreak == other.maxLossStreak &&
          profit == other.profit &&
          roi == other.roi &&
          avgBetSize == other.avgBetSize &&
          bankerProbability == other.bankerProbability &&
          playerProbability == other.playerProbability &&
          sessionDuration == other.sessionDuration &&
          isPaused == other.isPaused;

  @override
  int get hashCode => Object.hash(
        totalHands,
        totalBets,
        wins,
        losses,
        winRate,
        sequenceCompletions,
        currentStreak,
        maxLossStreak,
        profit,
        roi,
        avgBetSize,
        bankerProbability,
        playerProbability,
        sessionDuration,
        isPaused,
      );
}
