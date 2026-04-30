// Pure functions for NOVA Sequence betting calculations
// No side effects, no mutation - all functions are deterministic

import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/core/constants/game_constants.dart';

// =============================================================================
// KELLY CRITERION - Pure Functions
// =============================================================================

/// Calculate the Kelly fraction for a bet
double calculateKellyFraction({
  required double probability,
  required double odds,
}) {
  if (odds <= 0 || probability <= 0 || probability >= 1) return 0.0;

  final edge = calculateExpectedValuePercentage(
    probability: probability,
    odds: odds,
  );

  return edge <= 0 ? 0.0 : edge.clamp(0.0, 1.0);
}

/// Calculate fractional Kelly (conservative approach)
double calculateFractionalKelly({
  required double probability,
  required double odds,
  required double fraction,
}) {
  final fullKelly = calculateKellyFraction(
    probability: probability,
    odds: odds,
  );
  return fullKelly * fraction;
}

// =============================================================================
// EXPECTED VALUE - Pure Functions
// =============================================================================

/// Calculate expected value of a bet
double calculateExpectedValue({
  required double probability,
  required double odds,
  required int betAmount,
}) {
  final expectedWin = probability * odds * betAmount;
  final expectedLoss = (1 - probability) * betAmount;
  return expectedWin - expectedLoss;
}

/// Calculate EV as a percentage
double calculateExpectedValuePercentage({
  required double probability,
  required double odds,
}) {
  return (probability * odds) - (1 - probability);
}

// =============================================================================
// PROGRESSION - Pure Functions
// =============================================================================

/// Get the current bet multiplier from the progression
int getProgressionMultiplier({
  required List<int> progression,
  required int sequenceStep,
}) {
  if (progression.isEmpty) return 1;
  if (sequenceStep < 0) {
    return progression.first;
  }
  if (sequenceStep >= progression.length) {
    return progression.last;
  }
  return progression[sequenceStep];
}

/// Calculate bet amount based on unit size and progression
int calculateBetAmount({
  required int unitSize,
  required List<int> progression,
  required int sequenceStep,
  required int tableMinimum,
  required int tableMaximum,
}) {
  final multiplier = getProgressionMultiplier(
    progression: progression,
    sequenceStep: sequenceStep,
  );
  
  var betAmount = unitSize * multiplier;
  
  // Apply table limits
  betAmount = math.max(tableMinimum, betAmount);
  betAmount = math.min(tableMaximum, betAmount);
  
  return betAmount;
}

/// Get the next sequence step after a win
int getNextSequenceStepAfterWin({
  required List<int> progression,
  required int currentStep,
}) {
  final nextStep = currentStep + 1;
  if (nextStep >= progression.length) {
    return 0; // Reset to beginning after completing sequence
  }
  return nextStep;
}

/// Get the sequence step after a loss (always reset to beginning)
int getSequenceStepAfterLoss() => 0;

/// Get sequence step after tie (no change)
int getSequenceStepAfterTie({required int currentStep}) => currentStep;

/// Backwards-compatibility: old API name for calculateBetAmount
int calculateProgressionBetAmount({
  required List<int> progression,
  required int sequenceStep,
  required int unitSize,
  required int tableMinimum,
  required int tableMaximum,
}) {
  return calculateBetAmount(
    unitSize: unitSize,
    progression: progression,
    sequenceStep: sequenceStep,
    tableMinimum: tableMinimum,
    tableMaximum: tableMaximum,
  );
}

// =============================================================================
// STOP-LOSS - Pure Functions
// =============================================================================

/// Check if emergency stop should be triggered
bool shouldTriggerEmergencyStop({
  required int currentBankroll,
  required int startingBankroll,
}) {
  final threshold = startingBankroll * (1 - GameConstants.emergencyStopLoss);
  return currentBankroll <= threshold;
}

/// Check if soft stop should be triggered
bool shouldTriggerSoftStop({
  required int currentBankroll,
  required int startingBankroll,
}) {
  final threshold = startingBankroll * (1 - GameConstants.softStopLoss);
  return currentBankroll <= threshold;
}

/// Check if take profit should be triggered
bool shouldTriggerTakeProfit({
  required int currentBankroll,
  required int startingBankroll,
}) {
  final target = startingBankroll * (1 + GameConstants.takeProfitTarget);
  return currentBankroll >= target;
}

/// Check if max consecutive losses reached
bool shouldStopAfterConsecutiveLosses({
  required int consecutiveLosses,
  required int maxConsecutiveLosses,
}) {
  return consecutiveLosses >= maxConsecutiveLosses;
}

// =============================================================================
// SHOE STATE - Pure Functions
// =============================================================================

/// Calculate penetration percentage
double calculatePenetration({
  required int cardsDealt,
  required int totalCards,
}) {
  return totalCards > 0 ? cardsDealt / totalCards : 0.0;
}

/// Check if should stop due to penetration
bool shouldStopDueToPenetration({
  required double penetration,
}) {
  return penetration >= GameConstants.penetrationThreshold;
}

// =============================================================================
// DRAGON 7 CARD COUNTING - Pure Functions
// =============================================================================

/// Calculate running count from a card
/// Uses Eliot Jacobson's balanced count system
int calculateCardCount(int card) {
  if (card == 1) return -1;
  if (card >= 2 && card <= 7) return 1;
  if (card == 8 || card == 9) return 0;
  if (card >= 10 && card <= 13) return -1;
  
  return 0;
}

/// Calculate true count from running count
double calculateTrueCount({
  required int runningCount,
  required double decksRemaining,
}) {
  // Guard against division by zero: decksRemaining must be > 0
  if (decksRemaining <= 0) return runningCount.toDouble();
  return runningCount / decksRemaining;
}

/// Determine Dragon 7 bet amount based on true count
int calculateDragon7BetAmount({
  required double trueCount,
  required int unitSize,
  required int tableMinimum,
  required int tableMaximum,
}) {
  int multiplier;
  
  if (trueCount < GameConstants.dragon7BetThreshold) {
    return 0; // Don't bet
  } else if (trueCount < GameConstants.dragon7MinCount) {
    multiplier = 1; // Minimal bet
  } else if (trueCount < 25) {
    multiplier = 2; // Moderate bet
  } else {
    multiplier = 5; // Maximum bet
  }
  
  var betAmount = unitSize * multiplier;
  betAmount = math.max(tableMinimum, betAmount);
  betAmount = math.min(tableMaximum, betAmount);
  
  return betAmount;
}

// =============================================================================
// TILT DETECTION - Pure Functions
// =============================================================================

/// Tilt detection result
class TiltSignal {
  final bool isTilted;
  final int score;
  final List<String> warnings;

  const TiltSignal({
    required this.isTilted,
    required this.score,
    required this.warnings,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TiltSignal &&
          isTilted == other.isTilted &&
          score == other.score &&
          listEquals(warnings, other.warnings);

  @override
  int get hashCode => Object.hash(isTilted, score, Object.hashAll(warnings));
}

/// Detect potential tilt (emotional, irrational betting) from recent betting behavior.
///
/// Two warning signals are tracked:
/// 1. 'size_escalation': Bet sizes have high variance (stdDev > 2.0x mean)
///    - Indicates emotional increases following losses
/// 2. 'loss_chasing': Bet amount increases after a loss
///    - Classic tilt pattern of trying to recover losses immediately
///
/// Score accumulates warning count. Tilt is triggered when score >= 2.
TiltSignal detectTiltFromHistory(List<HandResult> recentHistory) {
  if (recentHistory.isEmpty) {
    return const TiltSignal(
      isTilted: false,
      score: 0,
      warnings: [],
    );
  }

  final signals = <String>[];

  // Signal 1: Detect bet size escalation (coefficient of variation > 2.0)
  if (recentHistory.length >= 5) {
    final betSizes = recentHistory.map((h) => h.betAmount).toList();
    // Guard against division by zero: betSizes must not be empty
    if (betSizes.isNotEmpty) {
      final meanBet = betSizes.reduce((a, b) => a + b) / betSizes.length;
      final variance = betSizes
        .map((b) => math.pow(b - meanBet, 2))
        .reduce((a, b) => a + b) / betSizes.length;
      final stdDev = math.sqrt(variance);

      // High variance relative to mean indicates unstable bet sizing
      if (meanBet > 0 && stdDev / meanBet > 2.0) {
        signals.add('size_escalation');
      }
    }
  }

  // Signal 2: Detect loss chasing (increasing bet after a loss)
  // Only consider hands where bets were actually placed (profit != null).
  if (recentHistory.length >= 3) {
    bool hasChasing = false;
    final bettingHands = recentHistory.where((h) => h.profit != null).toList();
    for (var i = 1; i < bettingHands.length; i++) {
      if (bettingHands[i - 1].profit! < 0 &&
          bettingHands[i].betAmount > bettingHands[i - 1].betAmount) {
        hasChasing = true;
        break;
      }
    }
    if (hasChasing) {
      signals.add('loss_chasing');
    }
  }

  final score = signals.length;

  return TiltSignal(
    isTilted: score >= 2,
    score: score,
    warnings: signals,
  );
}

/// Backwards-compatible simpler tilt detector used by older tests.
bool detectTiltLegacy({
  required int consecutiveLosses,
  required int consecutiveWins,
  required int sessionBankroll,
  required int startingBankroll,
  int lossThreshold = 5,
  double bankrollDropThreshold = 0.2,
}) {
  if (consecutiveLosses >= lossThreshold) return true;
  if (startingBankroll <= 0) return false;
  final drop = (startingBankroll - sessionBankroll) / startingBankroll;
  if (drop >= bankrollDropThreshold) return true;
  return false;
}

/// Compatibility wrapper: accepts either a recentHistory List (returns TiltSignal)
/// or the legacy param set (returns bool).
dynamic detectTilt({
  List<HandResult>? recentHistory,
  int consecutiveLosses = 0,
  int consecutiveWins = 0,
  int sessionBankroll = 0,
  int startingBankroll = 1,
  int lossThreshold = 5,
  double bankrollDropThreshold = 0.2,
}) {
  if (recentHistory != null) {
    return detectTiltFromHistory(recentHistory);
  }

  return detectTiltLegacy(
    consecutiveLosses: consecutiveLosses,
    consecutiveWins: consecutiveWins,
    sessionBankroll: sessionBankroll,
    startingBankroll: startingBankroll,
    lossThreshold: lossThreshold,
    bankrollDropThreshold: bankrollDropThreshold,
  );
}

// =============================================================================
// STREAK ANALYSIS - Pure Functions
// =============================================================================

/// Streak analysis result
class StreakAnalysis {
  final int currentStreak;
  final int maxStreak;
  final double expectedStreak;
  final bool isAnomaly;

  const StreakAnalysis({
    required this.currentStreak,
    required this.maxStreak,
    required this.expectedStreak,
    required this.isAnomaly,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StreakAnalysis &&
          currentStreak == other.currentStreak &&
          maxStreak == other.maxStreak &&
          expectedStreak == other.expectedStreak &&
          isAnomaly == other.isAnomaly;

  @override
  int get hashCode =>
      Object.hash(currentStreak, maxStreak, expectedStreak, isAnomaly);
}

/// Analyze streak patterns in recent hands
StreakAnalysis analyzeStreakPattern(List<HandResult> history, {int windowSize = 10}) {
  if (history.isEmpty) {
    return const StreakAnalysis(
      currentStreak: 0,
      maxStreak: 0,
      expectedStreak: 0,
      isAnomaly: false,
    );
  }
  
  final recentHistory = history.length > windowSize 
    ? history.sublist(history.length - windowSize)
    : history;
  
  int currentStreak = 0;
  int maxStreak = 0;
  
  for (final hand in recentHistory) {
    if (hand.profit != null && hand.profit! > 0) {
      currentStreak++;
      maxStreak = math.max(maxStreak, currentStreak);
    } else {
      currentStreak = 0;
    }
  }
  
  // Expected streak length for geometric distribution
  const p = GameConstants.bankerProbability;
  const expectedStreak = 1 / (1 - p);
  
  return StreakAnalysis(
    currentStreak: currentStreak,
    maxStreak: maxStreak,
    expectedStreak: expectedStreak,
    isAnomaly: maxStreak > expectedStreak * 2,
  );
}

// Legacy streak analysis API expected by older tests.
enum StreakType { winning, losing, neutral }

class StreakResult {
  final int currentStreak;
  final StreakType streakType;

  const StreakResult({required this.currentStreak, required this.streakType});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StreakResult &&
          currentStreak == other.currentStreak &&
          streakType == other.streakType;

  @override
  int get hashCode => Object.hash(currentStreak, streakType);
}

StreakResult analyzeStreak(List<HandOutcome> history, HandOutcome currentOutcome) {
  if (history.isEmpty) return const StreakResult(currentStreak: 0, streakType: StreakType.neutral);
  final lastType = history.last.runtimeType;
  var currentStreak = 0;

  for (final hand in history.reversed) {
    if (hand.runtimeType != lastType) {
      break;
    }
    currentStreak++;
  }

  if (lastType == TieOutcome || currentOutcome is TieOutcome) {
    return StreakResult(currentStreak: currentStreak, streakType: StreakType.neutral);
  }

  if (lastType == BankerOutcome || lastType == PlayerOutcome) {
    return StreakResult(currentStreak: currentStreak, streakType: StreakType.winning);
  }

  return StreakResult(currentStreak: currentStreak, streakType: StreakType.neutral);
}

/// Backwards-compatibility: calculate EV from `HandOutcome`
double calculateHandEV({required HandOutcome outcome, required int betAmount}) {
  if (outcome.payoutOdds <= 0) {
    return -outcome.probability * betAmount;
  }

  return outcome.probability * outcome.payoutOdds * betAmount;
}
