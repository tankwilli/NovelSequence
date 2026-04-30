// Bayesian tracking for hand probabilities
// Beta-Binomial conjugate pair for real-time probability estimation

import 'dart:math' as math;
import 'package:flutter/foundation.dart' show mapEquals;

/// Beta-Binomial tracker for binary outcomes (win/loss)
/// Uses conjugate prior inference for efficient updates
class BayesianTracker {
  /// Number of observed wins (alpha - 1)
  final int wins;
  
  /// Number of observed losses (beta - 1)
  final int losses;
  
  /// Prior alpha (default: 1 = uniform)
  final int priorAlpha;
  
  /// Prior beta (default: 1 = uniform)
  final int priorBeta;

  const BayesianTracker({
    this.wins = 0,
    this.losses = 0,
    this.priorAlpha = 1,
    this.priorBeta = 1,
  });

  /// Posterior alpha (wins + prior)
  int get alpha => wins + priorAlpha;
  
  /// Posterior beta (losses + prior)
  int get beta => losses + priorBeta;
  
  /// Total observations
  int get totalObservations => wins + losses;
  
  /// Observed win rate with a neutral default until data arrives.
  /// Bayesian posterior mean: E[p] = alpha / (alpha + beta).
  /// Naturally returns 0.5 with a uniform prior and no observations.
  double get probability => alpha / (alpha + beta);
  
  /// Check if we have any data
  bool get hasData => totalObservations > 0;

  /// Update with a win
  BayesianTracker copyWithWin() => BayesianTracker(
    wins: wins + 1,
    losses: losses,
    priorAlpha: priorAlpha,
    priorBeta: priorBeta,
  );

  /// Update with a loss
  BayesianTracker copyWithLoss() => BayesianTracker(
    wins: wins,
    losses: losses + 1,
    priorAlpha: priorAlpha,
    priorBeta: priorBeta,
  );

  /// Get confidence interval (Bayesian credible interval).
  ///
  /// For small samples (n < 30): Uses Jeffreys interval (z=1.65)
  /// For large samples (n >= 30): Uses normal approximation
  ///   - confidence=0.95 uses z=1.96 (95% CI)
  ///   - confidence=0.90 uses z=1.645 (90% CI)
  ///
  /// Returns bounded interval [0.0, 1.0] as probabilities must be in valid range.
  (double, double) getConfidenceInterval({double confidence = 0.95}) {
    if (!hasData) return (0.0, 1.0);

    final p = probability; // Posterior mean
    final n = alpha + beta; // Total observations

    if (n < 30) {
      // Use Jeffreys interval for small sample sizes to account for uncertainty
      final se = math.sqrt(p * (1 - p) / n);
      final lower = p - 1.65 * se;
      final upper = p + 1.65 * se;
      return (
        math.max(0.0, lower),
        math.min(1.0, upper),
      );
    }

    // Normal approximation for large samples (n >= 30)
    final se = math.sqrt(p * (1 - p) / n);
    final z = confidence == 0.95 ? 1.96 : 1.645;

    return (
      math.max(0.0, p - z * se),
      math.min(1.0, p + z * se),
    );
  }

  /// Probability that the true probability exceeds a threshold.
  ///
  /// Uses confidence interval to estimate whether true probability likely exceeds threshold:
  /// - If threshold below lower bound: Return 1.0 (almost certain exceeds)
  /// - If threshold above upper bound: Return 0.0 (almost certain doesn't exceed)
  /// - Otherwise: Linear interpolation within bounds
  double probabilityExceedsThreshold(double threshold) {
    if (!hasData) return threshold < 0.5 ? 1.0 : 0.0;

    final (lower, upper) = getConfidenceInterval();

    if (threshold < lower) return 1.0; // Almost certain to exceed
    if (threshold > upper) return 0.0; // Almost certain to not exceed

    // Linear interpolation for threshold within confidence interval
    return 1.0 - ((threshold - lower) / (upper - lower));
  }

  @override
  String toString() => 'BayesianTracker(wins: $wins, losses: $losses, p: ${probability.toStringAsFixed(4)})';

    @override
    bool operator ==(Object other) =>
      identical(this, other) ||
      other is BayesianTracker &&
      wins == other.wins &&
      losses == other.losses &&
      priorAlpha == other.priorAlpha &&
      priorBeta == other.priorBeta;

    @override
    int get hashCode => Object.hash(wins, losses, priorAlpha, priorBeta);
}

// =============================================================================

/// Multi-outcome tracker for Banker/Player/Tie using Dirichlet-Multinomial
class DirichletTracker {
  /// Observation counts for each outcome
  final Map<String, int> observations;
  
  /// Prior counts (default: 1 = uniform)
  final Map<String, int> priors;

  const DirichletTracker({
    this.observations = const {'Banker': 0, 'Player': 0, 'Tie': 0},
    this.priors = const {'Banker': 1, 'Player': 1, 'Tie': 1},
  });

  /// Get posterior count
  int getCount(String outcome) =>
    (observations[outcome] ?? 0) + (priors[outcome] ?? 0);

  /// Total observations
  int get totalObservations =>
    observations.values.fold(0, (sum, count) => sum + count);

  /// Posterior probability
  double probability(String outcome) {
    final total = observations.entries
      .fold(0, (sum, e) => sum + e.value + (priors[e.key] ?? 0));
    if (total == 0) return 1.0 / observations.length.clamp(1, 100);
    return getCount(outcome) / total;
  }

  /// Update with an outcome
  DirichletTracker update(String outcome) {
    final newObservations = Map<String, int>.from(observations);
    newObservations[outcome] = (newObservations[outcome] ?? 0) + 1;
    return DirichletTracker(
      observations: newObservations,
      priors: priors,
    );
  }

  /// Get all probabilities as map
  Map<String, double> get probabilities => {
    'Banker': probability('Banker'),
    'Player': probability('Player'),
    'Tie': probability('Tie'),
  };

  @override
  String toString() => 'DirichletTracker(${observations.toString()})';

  @override
  bool operator ==(Object other) =>
    identical(this, other) ||
    other is DirichletTracker &&
    mapEquals(observations, other.observations) &&
    mapEquals(priors, other.priors);

  @override
  int get hashCode => Object.hash(
    observations['Banker'], observations['Player'], observations['Tie'],
    priors['Banker'], priors['Player'], priors['Tie'],
  );
}
