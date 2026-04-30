// Card counting system for Dragon 7 side bet
// Implements Eliot Jacobson's balanced count system

import 'dart:math' as math;
import 'package:nova_sequence/domain/functions/pure_functions.dart';

/// Card counting system for Dragon 7
/// Uses Jacobson's balanced count with high betting correlation (~0.85)
class Dragon7CardCounter {
  /// Running count
  final int runningCount;
  
  /// Cards seen
  final int cardsSeen;
  
  /// Number of decks in play
  final int numberOfDecks;
  
  /// Count at shoe start
  final int initialCount;

  const Dragon7CardCounter({
    this.runningCount = 0,
    this.cardsSeen = 0,
    this.numberOfDecks = 6,
    this.initialCount = 0,
  });

  /// Decks remaining
  double get decksRemaining {
    final remaining = (numberOfDecks * 52 - cardsSeen) / 52;
    return math.max(0.5, remaining); // Minimum 0.5 decks
  }

  /// True count (running count / decks remaining)
  double get trueCount => runningCount / decksRemaining;

  /// Penetration percentage
  double get penetration => cardsSeen / (numberOfDecks * 52);

  /// Check if should shuffle
  bool get shouldShuffle => penetration >= 0.75;

  /// Update with a seen card
  Dragon7CardCounter seeCard(int cardValue) {
    return Dragon7CardCounter(
        runningCount: runningCount + calculateCardCount(cardValue),
      cardsSeen: cardsSeen + 1,
      numberOfDecks: numberOfDecks,
      initialCount: initialCount,
    );
  }

  /// Update with multiple cards
  Dragon7CardCounter seeCards(List<int> cardValues) {
      if (cardValues.isEmpty) return this;
      var countDelta = 0;
      for (final card in cardValues) {
        countDelta += calculateCardCount(card);
    }
      return Dragon7CardCounter(
        runningCount: runningCount + countDelta,
        cardsSeen: cardsSeen + cardValues.length,
        numberOfDecks: numberOfDecks,
        initialCount: initialCount,
      );
  }

  /// Get tag for card value (Jacobson's balanced count)
  /// Reset for new shoe
  Dragon7CardCounter reset() => const Dragon7CardCounter(
    runningCount: 0,
    cardsSeen: 0,
    numberOfDecks: 6,
    initialCount: 0,
  );

  /// Betting decision based on true count.
  ///
  /// True count thresholds and corresponding bet sizing:
  /// - tc < minBetThreshold: Don't bet (insufficient advantage)
  /// - 15 <= tc < 18: Minimal bet (1x unit)
  /// - 18 <= tc < 25: Moderate bet (2x unit)
  /// - tc >= 25: Maximum bet (5x unit)
  ///
  /// Bet amounts are clamped to table limits [tableMin, tableMax].
  Dragon7BetDecision getBetDecision({
    required int unitSize,
    required int tableMin,
    required int tableMax,
    required int minBetThreshold,
  }) {
    final tc = trueCount;

    Dragon7BetSize size;

    if (tc < minBetThreshold) {
      size = Dragon7BetSize.dontBet;
    } else if (tc < 18) {
      size = Dragon7BetSize.minimal;
    } else if (tc < 25) {
      size = Dragon7BetSize.moderate;
    } else {
      size = Dragon7BetSize.maximum;
    }

    int? betAmount;
    if (size != Dragon7BetSize.dontBet) {
      final multiplier = switch (size) {
        Dragon7BetSize.dontBet => 0,
        Dragon7BetSize.minimal => 1,
        Dragon7BetSize.moderate => 2,
        Dragon7BetSize.maximum => 5,
      };

      betAmount = (unitSize * multiplier).clamp(tableMin, tableMax);
    }

    return Dragon7BetDecision(
      shouldBet: size != Dragon7BetSize.dontBet,
      size: size,
      trueCount: tc,
      betAmount: betAmount,
    );
  }

  @override
  String toString() => 'Dragon7CardCounter(rc: $runningCount, tc: ${trueCount.toStringAsFixed(2)}, pen: ${(penetration * 100).toStringAsFixed(1)}%)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Dragon7CardCounter &&
          runningCount == other.runningCount &&
          cardsSeen == other.cardsSeen &&
          numberOfDecks == other.numberOfDecks &&
          initialCount == other.initialCount;

  @override
  int get hashCode => Object.hash(
        runningCount,
        cardsSeen,
        numberOfDecks,
        initialCount,
      );
}

/// Bet decision for Dragon 7
enum Dragon7BetSize {
  dontBet,
  minimal,
  moderate,
  maximum,
}

/// Dragon 7 betting decision result
class Dragon7BetDecision {
  final bool shouldBet;
  final Dragon7BetSize size;
  final double trueCount;
  final int? betAmount;

  const Dragon7BetDecision({
    required this.shouldBet,
    required this.size,
    required this.trueCount,
    this.betAmount,
  });
}
