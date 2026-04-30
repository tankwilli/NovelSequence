import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/engine/nova_engine.dart';

void main() {
  group('Full session lifecycle', () {
    test('fresh engine starts with expected bankroll and zero counters', () {
      final engine = NovaEngine.create(startingBankroll: 10000);

      expect(engine.session.currentBankroll, 10000);
      expect(engine.session.handsPlayed, 0);
      expect(engine.session.totalBets, 0);
      expect(engine.session.totalWins, 0);
      expect(engine.session.totalLosses, 0);
      expect(engine.session.sequenceCompletions, 0);
      expect(engine.session.profit, 0);
      expect(engine.progression.sequenceStep, 0);
      expect(engine.progression.completions, 0);
    });

    test('a win advances progression step and updates bankroll', () {
      final engine = NovaEngine.create(startingBankroll: 10000);

      final result = engine.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );

      // EZ Baccarat: Banker pays 1:1 (no commission) → profit = 100
      expect(result.progression.sequenceStep, 1);
      expect(result.session.currentBankroll, 10100);
    });

    test('a loss resets progression to step 0', () {
      var engine = NovaEngine.create(startingBankroll: 10000);

      // Advance to step 1 with a banker win
      engine = engine.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      expect(engine.progression.sequenceStep, 1);

      // Lose – player wins means the banker bet loses
      engine = engine.processHand(
        outcome: const PlayerOutcome(),
        didBet: true,
        betAmount: 300,
      );

      expect(engine.progression.sequenceStep, 0);
    });

    test('completing 1-3-2-6 sequence resets to step 0 and increments completions', () {
      var engine = NovaEngine.create(startingBankroll: 10000);

      for (var i = 0; i < 4; i++) {
        engine = engine.processHand(
          outcome: const BankerOutcome(),
          didBet: true,
          betAmount: engine.currentBetAmount,
        );
      }

      expect(engine.progression.sequenceStep, 0);
      expect(engine.progression.completions, 1);
    });

    test('4 consecutive losses stops betting with consecutiveLosses reason', () {
      // Default maxConsecutiveLosses = 4; bankroll after 4 × 100 losses = 9600,
      // well above the default 20 % stop-loss threshold of 8000.
      var engine = NovaEngine.create(startingBankroll: 10000);

      for (var i = 0; i < 4; i++) {
        engine = engine.processHand(
          outcome: const PlayerOutcome(),
          didBet: true,
          betAmount: 100,
        );
      }

      expect(engine.getDecision().shouldBet, isFalse);
      expect(engine.getDecision().reason, StopReason.consecutiveLosses);
    });
  });

  group('Stop conditions', () {
    test('stop loss triggers emergencyStop when bankroll reaches threshold', () {
      // 10 % stop loss → threshold = 9000.
      // Raise maxConsecutiveLosses so it does not fire before bankroll drops.
      var engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(
          stopLossPercentage: 0.10,
          maxConsecutiveLosses: 1000,
          // Use 5% unit sizing so stop loss is hit before the 6-hand
          // signal guard can fire.
          baseUnitPercentage: 0.05,
        ),
      );

      while (engine.getDecision().shouldBet) {
        final decision = engine.getDecision();
        engine = engine.processHand(
          outcome: const PlayerOutcome(),
          didBet: true,
          betAmount: decision.betAmount!,
        );
      }

      expect(engine.getDecision().shouldBet, isFalse);
      expect(engine.getDecision().reason, StopReason.emergencyStop);
      expect(engine.session.currentBankroll, lessThanOrEqualTo(9000));
    });

    test('session hand limit stops betting after configured hand count', () {
      var engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(maxSessionHands: 3),
      );

      for (var i = 0; i < 3; i++) {
        engine = engine.processHand(
          outcome: const BankerOutcome(),
          didBet: true,
          betAmount: 100,
        );
      }

      expect(engine.session.handsPlayed, 3);
      expect(engine.getDecision().shouldBet, isFalse);
      expect(engine.getDecision().reason, StopReason.sessionHandLimit);
    });

    test('take profit stops betting when bankroll exceeds target', () {
      // 20 % take-profit target → threshold = 12 000.
      var engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(takeProfitPercentage: 0.20),
      );

      while (engine.getDecision().shouldBet) {
        final decision = engine.getDecision();
        engine = engine.processHand(
          outcome: const BankerOutcome(),
          didBet: true,
          betAmount: decision.betAmount!,
        );
      }

      expect(engine.getDecision().shouldBet, isFalse);
      expect(engine.getDecision().reason, StopReason.takeProfit);
      expect(engine.session.currentBankroll, greaterThanOrEqualTo(12000));
    });
  });

  group('Banker tracker accumulates correctly', () {
    test('3 banker wins yield wins=3 and probability > 0.5', () {
      // bankerTracker only calls copyWithWin() – losses are never tracked on it.
      // After 3 banker wins: alpha = 3+1 = 4, beta = 0+1 = 1 → p = 4/5 = 0.8.
      // The two additional player wins go into playerTracker, not bankerTracker.
      var engine = NovaEngine.create(startingBankroll: 10000);

      for (var i = 0; i < 3; i++) {
        engine = engine.processHand(
          outcome: const BankerOutcome(),
          didBet: true,
          betAmount: 100,
        );
      }
      for (var i = 0; i < 2; i++) {
        engine = engine.processHand(
          outcome: const PlayerOutcome(),
          didBet: true,
          betAmount: 100,
        );
      }

      expect(engine.bankerTracker.wins, 3);
      expect(engine.bankerTracker.probability, greaterThan(0.5));
    });

    test('Dragon7Outcome updates bankerTracker (regression: Dragon7 is a banker win)', () {
      final engine = NovaEngine.create(startingBankroll: 10000);

      final result = engine.processHand(
        outcome: const Dragon7Outcome(),
        didBet: true,
        betAmount: 100,
      );

      expect(result.bankerTracker.wins, 1);
    });
  });

  group('Pause/resume behaviour', () {
    test('paused engine returns shouldBet=false with reason paused', () {
      final engine = NovaEngine.create(startingBankroll: 10000);
      final paused = engine.pauseSession();

      expect(paused.getDecision().shouldBet, isFalse);
      expect(paused.getDecision().reason, StopReason.paused);
    });

    test('resumed engine returns shouldBet=true from a fresh session', () {
      final engine = NovaEngine.create(startingBankroll: 10000);
      final resumed = engine.pauseSession().resumeSession();

      expect(resumed.getDecision().shouldBet, isTrue);
      expect(resumed.session.isPaused, isFalse);
    });

    test('pause reason is preserved in session state and betting decision', () {
      const pauseReason = 'Table break';
      final engine = NovaEngine.create(startingBankroll: 10000);
      final paused = engine.pauseSession(pauseReason);

      expect(paused.session.pauseReason, pauseReason);
      expect(paused.getDecision().pauseReason, pauseReason);
    });
  });

  group('Bankroll calculation', () {
    test('banker win with 100 bet yields profit=100 and bankroll=10100', () {
      // EZ Baccarat: no commission, Banker pays 1:1.
      final engine = NovaEngine.create(startingBankroll: 10000);

      final result = engine.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );

      expect(result.session.profit, 100);
      expect(result.session.currentBankroll, 10100);
    });

    test('player win with 100 bet yields profit=100 and bankroll=10100', () {
      // Engine configured to bet on Player; Player win pays 1:1.
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(preferredBet: 'Player'),
      );

      final result = engine.processHand(
        outcome: const PlayerOutcome(),
        didBet: true,
        betAmount: 100,
      );

      expect(result.session.profit, 100);
      expect(result.session.currentBankroll, 10100);
    });

    test('tie with 100 bet yields profit=0 and bankroll unchanged', () {
      final engine = NovaEngine.create(startingBankroll: 10000);

      final result = engine.processHand(
        outcome: const TieOutcome(),
        didBet: true,
        betAmount: 100,
      );

      expect(result.session.profit, 0);
      expect(result.session.currentBankroll, 10000);
    });

    test('banker bet on player win loses 100 and bankroll=9900', () {
      // Default preferredBet='Banker'; a PlayerOutcome is a loss.
      final engine = NovaEngine.create(startingBankroll: 10000);

      final result = engine.processHand(
        outcome: const PlayerOutcome(),
        didBet: true,
        betAmount: 100,
      );

      expect(result.session.profit, -100);
      expect(result.session.currentBankroll, 9900);
    });
  });
}
