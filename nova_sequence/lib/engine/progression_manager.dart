// Progression manager for 1-3-2-6 sequence
// Pure functional implementation - immutable state

import 'package:flutter/foundation.dart' show listEquals;

import 'package:nova_sequence/core/constants/game_constants.dart';

/// Manages the 1-3-2-6 betting progression
/// Immutable - all methods return new instances
class ProgressionManager {
  /// Current step in the progression (0-3 for 1-3-2-6)
  final int sequenceStep;
  
  /// The progression sequence (default: [1, 3, 2, 6])
  final List<int> progression;
  
  /// Number of sequence completions
  final int completions;
  
  /// Consecutive wins in current streak
  final int consecutiveWins;
  
  /// Consecutive losses in current streak  
  final int consecutiveLosses;

  const ProgressionManager({
    this.sequenceStep = 0,
    this.progression = GameConstants.defaultProgression,
    this.completions = 0,
    this.consecutiveWins = 0,
    this.consecutiveLosses = 0,
  });

  /// Initial state
  factory ProgressionManager.initial() => const ProgressionManager();

  /// Get current multiplier
  int get currentMultiplier {
    if (progression.isEmpty) return 1;
    if (sequenceStep >= progression.length) {
      return progression.last;
    }
    return progression[sequenceStep];
  }

  /// Get next multiplier (peek)
  int get nextMultiplier {
    if (progression.isEmpty) return 1;
    final nextStep = sequenceStep + 1;
    if (nextStep >= progression.length) {
      return progression.first;
    }
    return progression[nextStep];
  }

  /// Check if sequence is complete
  bool get isSequenceComplete => sequenceStep == progression.length - 1;

  /// Calculate bet amount for current step
  int calculateBetAmount({
    required int unitSize,
    required int tableMinimum,
    required int tableMaximum,
  }) {
    final bet = unitSize * currentMultiplier;
    return bet.clamp(tableMinimum, tableMaximum);
  }

  /// Process a win and return new state
  ProgressionManager processWin() {
    var newStep = sequenceStep + 1;
    var newCompletions = completions;
    final newWins = consecutiveWins + 1;
    const newLosses = 0;
    
    // Check if sequence completed
    if (newStep >= progression.length) {
      newStep = 0;
      newCompletions++;
    }
    
    return ProgressionManager(
      sequenceStep: newStep,
      progression: progression,
      completions: newCompletions,
      consecutiveWins: newWins,
      consecutiveLosses: newLosses,
    );
  }

  /// Process a loss and return new state
  ProgressionManager processLoss() {
    return ProgressionManager(
      sequenceStep: 0, // Reset to beginning
      progression: progression,
      completions: completions,
      consecutiveWins: 0,
      consecutiveLosses: consecutiveLosses + 1,
    );
  }

  /// Process a tie - no change to sequence
  ProgressionManager processTie() {
    return ProgressionManager(
      sequenceStep: sequenceStep,
      progression: progression,
      completions: completions,
      consecutiveWins: consecutiveWins,
      consecutiveLosses: consecutiveLosses,
    );
  }

  /// Check if should stop after consecutive losses
  bool shouldStopAfterLosses(int maxLosses) {
    return consecutiveLosses >= maxLosses;
  }

  /// Create progression with different sequence
  ProgressionManager withSequence(List<int> newProgression) {
    if (newProgression.isEmpty) {
      throw ArgumentError('progression must not be empty');
    }

    return ProgressionManager(
      sequenceStep: sequenceStep,
      progression: newProgression,
      completions: completions,
      consecutiveWins: consecutiveWins,
      consecutiveLosses: consecutiveLosses,
    );
  }

  /// Reset to initial state
  ProgressionManager reset() => ProgressionManager.initial();

  @override
  String toString() => 'ProgressionManager(step: $sequenceStep, mult: $currentMultiplier, wins: $consecutiveWins, losses: $consecutiveLosses)';

    @override
    bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProgressionManager &&
      sequenceStep == other.sequenceStep &&
      completions == other.completions &&
      consecutiveWins == other.consecutiveWins &&
      consecutiveLosses == other.consecutiveLosses &&
      listEquals(progression, other.progression);

    @override
    int get hashCode => Object.hash(
      sequenceStep, completions, consecutiveWins, consecutiveLosses,
      Object.hashAll(progression),
    );
}

// =============================================================================

/// Variant progressions available
class ProgressionVariants {
  ProgressionVariants._();

  static const List<int> conservative = [1, 2, 3, 4];
  static const List<int> standard = [1, 3, 2, 6];
  static const List<int> aggressive = [1, 3, 2, 6, 10];
  // Golden Ratio variant uses standard progression with φ^-3 Kelly factor applied separately
  static const List<int> goldenRatio = standard;

  /// Get variant by name
  static List<int> getVariant(String name) {
    return switch (name.toLowerCase()) {
      'conservative' => conservative,
      'aggressive' => aggressive,
      'goldenratio' || 'golden ratio' => goldenRatio,
      _ => standard,
    };
  }

  /// Get variant names
  static List<String> get names => ['Conservative', 'Standard', 'Aggressive', 'Golden Ratio'];
}
