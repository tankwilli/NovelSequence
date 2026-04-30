// Unit tests for trackers

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/trackers/bayesian_tracker.dart';
import 'package:nova_sequence/domain/trackers/dragon7_counter.dart';

void main() {
  group('BayesianTracker', () {
    test('initial state has correct defaults', () {
      const tracker = BayesianTracker();
      expect(tracker.wins, 0);
      expect(tracker.losses, 0);
      expect(tracker.probability, closeTo(0.5, 0.001));
    });

    test('update with win increments wins', () {
      const tracker = BayesianTracker();
      final updated = tracker.copyWithWin();
      expect(updated.wins, 1);
      expect(updated.losses, 0);
    });

    test('update with loss increments losses', () {
      const tracker = BayesianTracker();
      final updated = tracker.copyWithLoss();
      expect(updated.wins, 0);
      expect(updated.losses, 1);
    });

    test('probability updates correctly', () {
      var tracker = const BayesianTracker();
      tracker = tracker.copyWithWin().copyWithWin().copyWithWin(); // 3 wins
      tracker = tracker.copyWithLoss().copyWithLoss(); // 2 losses
        // Bayesian posterior mean: (wins+prior) / (wins+losses+2*prior) = (3+1)/(5+2) = 4/7
        expect(tracker.probability, closeTo(4 / 7, 0.001));
    });

    test('hasData returns false for no observations', () {
      const tracker = BayesianTracker();
      expect(tracker.hasData, false);
    });

    test('hasData returns true after observations', () {
      final tracker = const BayesianTracker().copyWithWin();
      expect(tracker.hasData, true);
    });

    test('confidence interval is calculated', () {
      var tracker = const BayesianTracker();
      for (int i = 0; i < 20; i++) {
        tracker = tracker.copyWithWin();
      }
      for (int i = 0; i < 20; i++) {
        tracker = tracker.copyWithLoss();
      }
      final (lower, upper) = tracker.getConfidenceInterval();
      expect(lower, lessThan(upper));
      expect(tracker.probability, greaterThan(lower));
      expect(tracker.probability, lessThan(upper));
    });
  });

  group('Dragon7CardCounter', () {
    test('initial state has correct defaults', () {
      const counter = Dragon7CardCounter();
      expect(counter.runningCount, 0);
      expect(counter.cardsSeen, 0);
    });

    test('seeCard updates running count', () {
      const counter = Dragon7CardCounter();
      // Ace = -1
      final updated = counter.seeCard(1);
      expect(updated.runningCount, -1);
    });

    test('seeCard handles different ranks', () {
      var counter = const Dragon7CardCounter();
      
      // 2 = +1
      counter = counter.seeCard(2);
      expect(counter.runningCount, 1);
      
      // 9 = 0
      counter = counter.seeCard(9);
      expect(counter.runningCount, 1);
      
      // 10, J, Q, K = -1
      counter = counter.seeCard(10);
      expect(counter.runningCount, 0);
    });

    test('true count calculated correctly', () {
      var counter = const Dragon7CardCounter();
      
      // See 52 cards (1 deck)
      for (int i = 0; i < 52; i++) {
        counter = counter.seeCard(2); // Low cards add +1
      }
      
      // True count should be running / decks remaining
      expect(counter.trueCount, greaterThan(0));
    });

    test('getBetDecision returns null when count too low', () {
      const counter = Dragon7CardCounter();
      final decision = counter.getBetDecision(
        unitSize: 100,
        tableMin: 100,
        tableMax: 1000,
        minBetThreshold: 5,
      );
      expect(decision.betAmount, isNull);
    });

    test('getBetDecision returns bet when count threshold met', () {
      var counter = const Dragon7CardCounter();
      
      // Build up count by seeing many low cards
      for (int i = 0; i < 30; i++) {
        counter = counter.seeCard(2); // +1 each
      }
      
      final decision = counter.getBetDecision(
        unitSize: 100,
        tableMin: 100,
        tableMax: 1000,
        minBetThreshold: 3,
      );
      expect(decision.betAmount, isNotNull);
    });
  });

  group('BayesianTracker extended', () {
    test('probabilityExceedsThreshold handles below, above, and middle thresholds', () {
      var tracker = const BayesianTracker();
      for (int i = 0; i < 12; i++) {
        tracker = tracker.copyWithWin();
      }
      for (int i = 0; i < 8; i++) {
        tracker = tracker.copyWithLoss();
      }

      final (lower, upper) = tracker.getConfidenceInterval();
      final middleThreshold = (lower + upper) / 2;

      expect(tracker.probabilityExceedsThreshold(lower - 0.05), 1.0);
      expect(tracker.probabilityExceedsThreshold(upper + 0.05), 0.0);

      final middleValue = tracker.probabilityExceedsThreshold(middleThreshold);
      expect(middleValue, greaterThan(0.0));
      expect(middleValue, lessThan(1.0));
    });

    test('getConfidenceInterval uses Jeffreys approximation for small samples', () {
      const tracker = BayesianTracker(wins: 5, losses: 5);

      final (lower, upper) = tracker.getConfidenceInterval();

      expect(lower, closeTo(0.2618, 0.001));
      expect(upper, closeTo(0.7382, 0.001));
    });
  });

  group('Dragon7CardCounter extended', () {
    test('getBetDecision does not bet when trueCount is below minBetThreshold', () {
      const counter = Dragon7CardCounter();
      final decision = counter.getBetDecision(
        unitSize: 100,
        tableMin: 100,
        tableMax: 1000,
        minBetThreshold: 5,
      );

      expect(decision.shouldBet, isFalse);
      expect(decision.size, Dragon7BetSize.dontBet);
      expect(decision.betAmount, isNull);
    });

    test('getBetDecision places a bet when trueCount is high', () {
      const counter = Dragon7CardCounter(runningCount: 108, cardsSeen: 0);
      final decision = counter.getBetDecision(
        unitSize: 100,
        tableMin: 100,
        tableMax: 1000,
        minBetThreshold: 3,
      );

      expect(decision.shouldBet, isTrue);
      expect(decision.trueCount, greaterThanOrEqualTo(18));
      expect(decision.betAmount, isNotNull);
    });

    test('reset clears runningCount and cardsSeen', () {
      const counter = Dragon7CardCounter(
        runningCount: 12,
        cardsSeen: 87,
        numberOfDecks: 8,
        initialCount: 5,
      );

      final resetCounter = counter.reset();

      expect(resetCounter.runningCount, 0);
      expect(resetCounter.cardsSeen, 0);
    });
  });

  group('BayesianTracker large-sample', () {
    test('getConfidenceInterval uses normal approximation for n >= 30', () {
      var tracker = const BayesianTracker();
      for (var i = 0; i < 14; i++) {
        tracker = tracker.copyWithWin();
      }
      for (var i = 0; i < 14; i++) {
        tracker = tracker.copyWithLoss();
      }
      // n = alpha+beta = 15+15 = 30; p = 0.5
      final (lower, upper) = tracker.getConfidenceInterval();
      expect(lower, greaterThan(0.0));
      expect(upper, lessThan(1.0));
      expect(lower, lessThan(tracker.probability));
      expect(upper, greaterThan(tracker.probability));
    });

    test('getConfidenceInterval with non-0.95 confidence gives narrower interval', () {
      var tracker = const BayesianTracker();
      for (var i = 0; i < 14; i++) {
        tracker = tracker.copyWithWin();
      }
      for (var i = 0; i < 14; i++) {
        tracker = tracker.copyWithLoss();
      }
      final (lower90, upper90) =
          tracker.getConfidenceInterval(confidence: 0.90);
      final (lower95, upper95) = tracker.getConfidenceInterval();
      // 90% CI is narrower than 95% CI
      expect(lower90, greaterThan(lower95));
      expect(upper90, lessThan(upper95));
    });

    test('toString contains BayesianTracker', () {
      const tracker = BayesianTracker(wins: 5, losses: 3);
      expect(tracker.toString(), contains('BayesianTracker'));
    });
  });

  group('Dragon7CardCounter coverage paths', () {
    test('shouldShuffle true when penetration >= 0.75', () {
      // 234 / (6*52) = 234/312 = 0.75
      const counter = Dragon7CardCounter(cardsSeen: 234);
      expect(counter.shouldShuffle, isTrue);
    });

    test('shouldShuffle false when penetration < 0.75', () {
      const counter = Dragon7CardCounter(cardsSeen: 233);
      expect(counter.shouldShuffle, isFalse);
    });

    test('toString contains Dragon7CardCounter', () {
      const counter = Dragon7CardCounter();
      expect(counter.toString(), contains('Dragon7CardCounter'));
    });

    test('getBetDecision returns moderate size when 18 <= tc < 25', () {
      // tc = 50 / max(0.5, (312-200)/52) = 50/2.154 ≈ 23.2
      const counter = Dragon7CardCounter(runningCount: 50, cardsSeen: 200);
      final decision = counter.getBetDecision(
        unitSize: 100,
        tableMin: 25,
        tableMax: 500,
        minBetThreshold: 15,
      );
      expect(decision.size, Dragon7BetSize.moderate);
    });

    test('getBetDecision returns maximum size when tc >= 25', () {
      // tc = 60 / 2.154 ≈ 27.8
      const counter = Dragon7CardCounter(runningCount: 60, cardsSeen: 200);
      final decision = counter.getBetDecision(
        unitSize: 100,
        tableMin: 25,
        tableMax: 500,
        minBetThreshold: 15,
      );
      expect(decision.size, Dragon7BetSize.maximum);
    });
  });

  group('DirichletTracker', () {
    test('initial state has correct defaults', () {
      const tracker = DirichletTracker();
      expect(tracker.observations['Banker'], 0);
      expect(tracker.observations['Player'], 0);
      expect(tracker.observations['Tie'], 0);
      expect(tracker.totalObservations, 0);
    });

    test('probability returns correct posterior mean after updates', () {
      // After 3 Banker observations with uniform prior (1 each):
      // Banker getCount = 3+1=4, Player=0+1=1, Tie=0+1=1 → total=6
      // probability('Banker') = 4/6 ≈ 0.6667
      final tracker = const DirichletTracker()
          .update('Banker')
          .update('Banker')
          .update('Banker');
      expect(tracker.probability('Banker'), closeTo(4 / 6, 0.001));
      expect(tracker.probability('Player'), closeTo(1 / 6, 0.001));
      expect(tracker.probability('Tie'), closeTo(1 / 6, 0.001));
    });

    test('probabilities map sums to 1.0', () {
      var tracker = const DirichletTracker();
      tracker = tracker.update('Banker').update('Player').update('Banker');
      final probs = tracker.probabilities;
      final total = probs.values.fold(0.0, (sum, p) => sum + p);
      expect(total, closeTo(1.0, 0.0001));
    });

    test('update increments correct outcome only', () {
      final tracker = const DirichletTracker().update('Player');
      expect(tracker.observations['Banker'], 0);
      expect(tracker.observations['Player'], 1);
      expect(tracker.observations['Tie'], 0);
    });

    test('getCount returns observation plus prior', () {
      final tracker = const DirichletTracker().update('Tie').update('Tie');
      expect(tracker.getCount('Tie'), 3); // 2 obs + 1 prior
      expect(tracker.getCount('Banker'), 1); // 0 obs + 1 prior
    });

    test('== and hashCode treat structurally equal trackers as equal', () {
      const a = DirichletTracker();
      const b = DirichletTracker();
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('== distinguishes trackers with different observations', () {
      const a = DirichletTracker();
      final b = const DirichletTracker().update('Banker');
      expect(a, isNot(equals(b)));
    });
  });
}
