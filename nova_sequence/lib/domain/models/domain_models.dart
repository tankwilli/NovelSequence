// Immutable domain models for NOVA Sequence
// Using classes and final fields for Dart compatibility

import 'package:flutter/foundation.dart' show listEquals;
import 'package:nova_sequence/core/constants/game_constants.dart';

// =============================================================================
// OUTCOME CLASSES
// =============================================================================

/// Base class for hand outcomes
sealed class HandOutcome {
  const HandOutcome();
  
  String get name;
  double get probability;
  double get payoutOdds;
}

/// Banker wins
final class BankerOutcome extends HandOutcome {
  const BankerOutcome();
  
  @override
  String get name => 'Banker';
  
  @override
  double get probability => GameConstants.bankerProbability;
  
  @override
  double get payoutOdds => 1.0; // EZ / no-commission baccarat: Banker pays even money
}

/// Player wins
final class PlayerOutcome extends HandOutcome {
  const PlayerOutcome();
  
  @override
  String get name => 'Player';
  
  @override
  double get probability => GameConstants.playerProbability;
  
  @override
  double get payoutOdds => 1.0;
}

/// Tie (push)
final class TieOutcome extends HandOutcome {
  const TieOutcome();
  
  @override
  String get name => 'Tie';
  
  @override
  double get probability => GameConstants.tieProbability;
  
  @override
  double get payoutOdds => 0.0;
}

/// Dragon 7 (Banker wins with 3-card total of 7)
final class Dragon7Outcome extends HandOutcome {
  const Dragon7Outcome();
  
  @override
  String get name => 'Dragon 7';
  
  @override
  double get probability => GameConstants.dragon7Frequency;
  
  @override
  double get payoutOdds => 40.0;
}

// =============================================================================
// RESULT CLASSES
// =============================================================================

/// Result of a single hand played
class HandResult {
  final int handNumber;
  final HandOutcome outcome;
  final bool didBet;
  final int betAmount;
  final int? dragon7BetAmount;
  final bool dragon7Hit;
  final int? profit;
  final int sequenceStepAfter;
  final int bankrollAfter;

  const HandResult({
    required this.handNumber,
    required this.outcome,
    required this.didBet,
    required this.betAmount,
    this.dragon7BetAmount,
    this.dragon7Hit = false,
    this.profit,
    required this.sequenceStepAfter,
    required this.bankrollAfter,
  });

  int get totalStake => betAmount + (dragon7BetAmount ?? 0);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HandResult &&
          handNumber == other.handNumber &&
          outcome == other.outcome &&
          didBet == other.didBet &&
          betAmount == other.betAmount &&
          dragon7BetAmount == other.dragon7BetAmount &&
          dragon7Hit == other.dragon7Hit &&
          profit == other.profit &&
          sequenceStepAfter == other.sequenceStepAfter &&
          bankrollAfter == other.bankrollAfter;

  @override
  int get hashCode => Object.hash(
        handNumber,
        outcome,
        didBet,
        betAmount,
        dragon7BetAmount,
        dragon7Hit,
        profit,
        sequenceStepAfter,
        bankrollAfter,
      );
}

// =============================================================================

/// Current state of the shoe
class ShoeState {
  final int cardsDealt;
  final int totalCards;
  final int runningCount;
  final double trueCount;
  final double penetration;
  final bool isShuffling;

  const ShoeState({
    required this.cardsDealt,
    required this.totalCards,
    required this.runningCount,
    required this.trueCount,
    required this.penetration,
    required this.isShuffling,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShoeState &&
          cardsDealt == other.cardsDealt &&
          totalCards == other.totalCards &&
          runningCount == other.runningCount &&
          trueCount == other.trueCount &&
          penetration == other.penetration &&
          isShuffling == other.isShuffling;

  @override
  int get hashCode => Object.hash(
        cardsDealt, totalCards, runningCount, trueCount, penetration, isShuffling);
}

// =============================================================================

/// Configuration for the NOVA Sequence system
class NovaConfig {
  final List<int> progression;
  final double baseUnitPercentage;
  final double maxBetPercentage;
  final double stopLossPercentage;
  final double takeProfitPercentage;
  final int maxConsecutiveLosses;
  final int maxSessionHands;
  final int maxSessionMinutes;
  final int tableMinimum;
  final int tableMaximum;
  final String preferredBet;
  final bool dragon7Enabled;
  final int dragon7MinCount;
  final double minSignalStrength;

  const NovaConfig({
    required this.progression,
    required this.baseUnitPercentage,
    required this.maxBetPercentage,
    required this.stopLossPercentage,
    required this.takeProfitPercentage,
    required this.maxConsecutiveLosses,
    required this.maxSessionHands,
    required this.maxSessionMinutes,
    required this.tableMinimum,
    required this.tableMaximum,
    required this.preferredBet,
    required this.dragon7Enabled,
    required this.dragon7MinCount,
    required this.minSignalStrength,
  })  : assert(baseUnitPercentage >= 0.001 && baseUnitPercentage <= 0.20,
            'baseUnitPercentage must be between 0.001 and 0.20'),
        assert(stopLossPercentage >= 0, 'stopLossPercentage must not be negative'),
        assert(takeProfitPercentage > 0, 'takeProfitPercentage must be positive'),
        assert(tableMinimum > 0, 'tableMinimum must be greater than 0'),
        assert(tableMaximum >= tableMinimum,
            'tableMaximum must be greater than or equal to tableMinimum'),
        assert(preferredBet == 'Banker' || preferredBet == 'Player',
            'preferredBet must be "Banker" or "Player"');
  
  /// Default configuration
  static NovaConfig defaultConfig() => const NovaConfig(
    progression: GameConstants.defaultProgression,
    baseUnitPercentage: GameConstants.baseUnitPercentage,
    maxBetPercentage: GameConstants.maxBetPercentage,
    stopLossPercentage: GameConstants.softStopLoss,
    takeProfitPercentage: GameConstants.takeProfitTarget,
    maxConsecutiveLosses: GameConstants.maxConsecutiveLosses,
    maxSessionHands: GameConstants.maxHandsPerSession,
    maxSessionMinutes: GameConstants.maxSessionMinutes,
    tableMinimum: 25,
    tableMaximum: 2000,
    preferredBet: 'Banker',
    dragon7Enabled: false,
    dragon7MinCount: GameConstants.dragon7MinCount,
    minSignalStrength: 0.03,
  );
  
  NovaConfig copyWith({
    List<int>? progression,
    double? baseUnitPercentage,
    double? maxBetPercentage,
    double? stopLossPercentage,
    double? takeProfitPercentage,
    int? maxConsecutiveLosses,
    int? maxSessionHands,
    int? maxSessionMinutes,
    int? tableMinimum,
    int? tableMaximum,
    String? preferredBet,
    bool? dragon7Enabled,
    int? dragon7MinCount,
    double? minSignalStrength,
  }) {
    final newProgression = progression ?? this.progression;
    assert(newProgression.isNotEmpty, 'progression must not be empty');
    // Normalise bet side to title-case so equality is case-insensitive.
    final bet = preferredBet ?? this.preferredBet;
    final normalisedBet = bet.isEmpty
        ? this.preferredBet
        : bet[0].toUpperCase() + bet.substring(1).toLowerCase();

    final safeBaseUnit = (baseUnitPercentage ?? this.baseUnitPercentage).clamp(0.001, 0.20);
    final safeMaxBet = (maxBetPercentage ?? this.maxBetPercentage).clamp(0.01, 1.0);
    final safeStopLoss = (stopLossPercentage ?? this.stopLossPercentage).clamp(0.05, 0.95);
    final safeTakeProfit = (takeProfitPercentage ?? this.takeProfitPercentage).clamp(0.01, 2.0);
    final safeMinSignal = (minSignalStrength ?? this.minSignalStrength).clamp(-0.5, 0.5);

    final requestedMin = tableMinimum ?? this.tableMinimum;
    final requestedMax = tableMaximum ?? this.tableMaximum;
    final safeTableMin = requestedMin < 1 ? 1 : requestedMin;
    final safeTableMax = requestedMax < safeTableMin ? safeTableMin : requestedMax;

    final safeLosses = (maxConsecutiveLosses ?? this.maxConsecutiveLosses).clamp(1, 20);
    final safeHands = (maxSessionHands ?? this.maxSessionHands).clamp(1, 500);
    final safeMinutes = (maxSessionMinutes ?? this.maxSessionMinutes).clamp(1, 24 * 60);
    final safeDragonCount = (dragon7MinCount ?? this.dragon7MinCount).clamp(0, 100);

    return NovaConfig(
      progression: newProgression,
      baseUnitPercentage: safeBaseUnit,
      maxBetPercentage: safeMaxBet,
      stopLossPercentage: safeStopLoss,
      takeProfitPercentage: safeTakeProfit,
      maxConsecutiveLosses: safeLosses,
      maxSessionHands: safeHands,
      maxSessionMinutes: safeMinutes,
      tableMinimum: safeTableMin,
      tableMaximum: safeTableMax,
      preferredBet: normalisedBet,
      dragon7Enabled: dragon7Enabled ?? this.dragon7Enabled,
      dragon7MinCount: safeDragonCount,
      minSignalStrength: safeMinSignal,
    );
  }

  @override
  bool operator ==(Object other) =>
    identical(this, other) ||
    other is NovaConfig &&
    listEquals(progression, other.progression) &&
    baseUnitPercentage == other.baseUnitPercentage &&
    maxBetPercentage == other.maxBetPercentage &&
    stopLossPercentage == other.stopLossPercentage &&
    takeProfitPercentage == other.takeProfitPercentage &&
    maxConsecutiveLosses == other.maxConsecutiveLosses &&
    maxSessionHands == other.maxSessionHands &&
    maxSessionMinutes == other.maxSessionMinutes &&
    tableMinimum == other.tableMinimum &&
    tableMaximum == other.tableMaximum &&
    preferredBet == other.preferredBet &&
    dragon7Enabled == other.dragon7Enabled &&
    dragon7MinCount == other.dragon7MinCount &&
    minSignalStrength == other.minSignalStrength;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(progression),
    baseUnitPercentage, maxBetPercentage, stopLossPercentage,
    takeProfitPercentage, maxConsecutiveLosses, maxSessionHands,
    maxSessionMinutes, tableMinimum, tableMaximum, preferredBet,
    dragon7Enabled, dragon7MinCount, minSignalStrength,
  );
}

// =============================================================================

// Sentinel used to detect "not supplied" vs explicit null in copyWith
const _absent = Object();

/// Immutable session state
class SessionState {
  final String sessionId;
  final int startingBankroll;
  final int currentBankroll;
  final int handsPlayed;
  final int sequenceStep;
  final int consecutiveWins;
  final int consecutiveLosses;
  final int totalBets;
  final int totalWins;
  final int totalLosses;
  final int sequenceCompletions;
  final int profit;
  final DateTime startTime;
  final DateTime? lastBetTime;
  final bool isActive;
  final bool isPaused;
  final String? pauseReason;

  const SessionState({
    required this.sessionId,
    required this.startingBankroll,
    required this.currentBankroll,
    required this.handsPlayed,
    required this.sequenceStep,
    required this.consecutiveWins,
    required this.consecutiveLosses,
    required this.totalBets,
    required this.totalWins,
    required this.totalLosses,
    required this.sequenceCompletions,
    required this.profit,
    required this.startTime,
    this.lastBetTime,
    required this.isActive,
    required this.isPaused,
    this.pauseReason,
  });
  
  /// Initial session state
  factory SessionState.initial({required int startingBankroll}) => SessionState(
    sessionId: DateTime.now().millisecondsSinceEpoch.toString(),
    startingBankroll: startingBankroll,
    currentBankroll: startingBankroll,
    handsPlayed: 0,
    sequenceStep: 0,
    consecutiveWins: 0,
    consecutiveLosses: 0,
    totalBets: 0,
    totalWins: 0,
    totalLosses: 0,
    sequenceCompletions: 0,
    profit: 0,
    startTime: DateTime.now(),
    lastBetTime: null,
    isActive: true,
    isPaused: false,
    pauseReason: null,
  );
  
  double get bankrollPercentage =>
      startingBankroll > 0 ? currentBankroll / startingBankroll : 0.0;
  
  int get unitSize => (currentBankroll * 0.01).round();

  Duration get elapsedDuration => DateTime.now().difference(startTime);

  int get elapsedMinutes => elapsedDuration.inMinutes;

  int unitSizeForConfig(NovaConfig config) {
    final configuredUnit = (currentBankroll * config.baseUnitPercentage).round();
    return configuredUnit.clamp(1, tableSafeMaximum(config)).toInt();
  }

  int tableSafeMaximum(NovaConfig config) {
    final bankrollCap = (currentBankroll * config.maxBetPercentage).round();
    return bankrollCap.clamp(config.tableMinimum, config.tableMaximum).toInt();
  }

  bool hasReachedStopLoss(NovaConfig config) {
    final threshold = startingBankroll * (1 - config.stopLossPercentage);
    return currentBankroll <= threshold;
  }

  bool hasReachedHandLimit(NovaConfig config) => handsPlayed >= config.maxSessionHands;

  bool hasReachedTimeLimit(NovaConfig config) => elapsedMinutes >= config.maxSessionMinutes;

  bool shouldStopForConfig(NovaConfig config) {
    return hasReachedStopLoss(config) ||
        hasReachedHandLimit(config) ||
        hasReachedTimeLimit(config);
  }

  bool shouldTakeProfitForConfig(NovaConfig config) {
    final target = startingBankroll * (1 + config.takeProfitPercentage);
    return currentBankroll >= target;
  }
  
  bool get shouldStop => 
    bankrollPercentage <= (1 - GameConstants.emergencyStopLoss) ||
    handsPlayed >= GameConstants.maxHandsPerSession;
  
  bool get shouldTakeProfit =>
    bankrollPercentage >= (1 + GameConstants.takeProfitTarget);

  SessionState copyWith({
    String? sessionId,
    int? startingBankroll,
    int? currentBankroll,
    int? handsPlayed,
    int? sequenceStep,
    int? consecutiveWins,
    int? consecutiveLosses,
    int? totalBets,
    int? totalWins,
    int? totalLosses,
    int? sequenceCompletions,
    int? profit,
    DateTime? startTime,
    DateTime? lastBetTime,
    bool? isActive,
    bool? isPaused,
    // Use the _absent sentinel so passing null explicitly clears the field.
    Object? pauseReason = _absent,
  }) => SessionState(
    sessionId: sessionId ?? this.sessionId,
    startingBankroll: startingBankroll ?? this.startingBankroll,
    currentBankroll: currentBankroll ?? this.currentBankroll,
    handsPlayed: handsPlayed ?? this.handsPlayed,
    sequenceStep: sequenceStep ?? this.sequenceStep,
    consecutiveWins: consecutiveWins ?? this.consecutiveWins,
    consecutiveLosses: consecutiveLosses ?? this.consecutiveLosses,
    totalBets: totalBets ?? this.totalBets,
    totalWins: totalWins ?? this.totalWins,
    totalLosses: totalLosses ?? this.totalLosses,
    sequenceCompletions: sequenceCompletions ?? this.sequenceCompletions,
    profit: profit ?? this.profit,
    startTime: startTime ?? this.startTime,
    lastBetTime: lastBetTime ?? this.lastBetTime,
    isActive: isActive ?? this.isActive,
    isPaused: isPaused ?? this.isPaused,
    pauseReason: pauseReason == _absent ? this.pauseReason : pauseReason as String?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionState &&
          sessionId == other.sessionId &&
          startingBankroll == other.startingBankroll &&
          currentBankroll == other.currentBankroll &&
          handsPlayed == other.handsPlayed &&
          sequenceStep == other.sequenceStep &&
          consecutiveWins == other.consecutiveWins &&
          consecutiveLosses == other.consecutiveLosses &&
          totalBets == other.totalBets &&
          totalWins == other.totalWins &&
          totalLosses == other.totalLosses &&
          sequenceCompletions == other.sequenceCompletions &&
          profit == other.profit &&
          startTime == other.startTime &&
          lastBetTime == other.lastBetTime &&
          isActive == other.isActive &&
          isPaused == other.isPaused &&
          pauseReason == other.pauseReason;

  @override
  int get hashCode => Object.hash(
        sessionId,
        startingBankroll,
        currentBankroll,
        handsPlayed,
        sequenceStep,
        consecutiveWins,
        consecutiveLosses,
        totalBets,
        totalWins,
        totalLosses,
        sequenceCompletions,
        profit,
        startTime,
        lastBetTime,
        isActive,
        isPaused,
        pauseReason,
      );
}
