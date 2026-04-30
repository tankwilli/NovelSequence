import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/domain/trackers/bayesian_tracker.dart';
import 'package:nova_sequence/domain/trackers/dragon7_counter.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/engine/progression_manager.dart';

void main() {
  group('NovaEngine config-driven behavior', () {
    test('custom base unit percentage affects bet amount', () {
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(
          baseUnitPercentage: 0.02,
          tableMinimum: 25,
          tableMaximum: 2000,
        ),
      );

      expect(engine.currentBetAmount, 200);
    });

    test('stop loss uses configured threshold', () {
      final config = NovaConfig.defaultConfig().copyWith(stopLossPercentage: 0.10);
      final session = SessionState.initial(startingBankroll: 1000).copyWith(
        currentBankroll: 900,
      );

      expect(session.hasReachedStopLoss(config), isTrue);
    });

    test('pause and resume affect betting decision', () {
      final engine = NovaEngine.create(startingBankroll: 10000);

      final paused = engine.pauseSession();
      expect(paused.getDecision().shouldBet, isFalse);
      expect(paused.getDecision().reason, StopReason.paused);

      final resumed = paused.resumeSession();
      expect(resumed.getDecision().reason, isNot(StopReason.paused));
    });

    test('dragon7 side bet pays independently from main bet', () {
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(
          dragon7Enabled: true,
          dragon7MinCount: 1,
        ),
      ).seeCards(List<int>.filled(6, 2));

      final result = engine.processHand(
        outcome: const Dragon7Outcome(),
        didBet: true,
        betAmount: 100,
        isDragon7Bet: true,
      );

      // EZ Baccarat: Dragon7 is a PUSH on the main Banker bet (mainProfit = 0),
      // Dragon7 side bet (100 units) pays 40:1 = 4000. Net: +4000.
      expect(result.session.currentBankroll, 14000);
      expect(result.handHistory.single.dragon7Hit, isTrue);
      expect(result.handHistory.single.dragon7BetAmount, isNotNull);
    });

    test('Dragon7 is push for Banker main bet progression', () {
      final engine = NovaEngine.create(startingBankroll: 10000).seeCards(
        List<int>.filled(6, 2),
      );

      final result = engine.processHand(
        outcome: const Dragon7Outcome(),
        didBet: true,
        betAmount: 100,
        isDragon7Bet: false,
      );

      // Main bet push keeps progression on same step.
      expect(result.progression.sequenceStep, engine.progression.sequenceStep);
      expect(result.handHistory.single.profit, 0);
    });

    test('session time limit can stop decisions', () {
      final config = NovaConfig.defaultConfig().copyWith(maxSessionMinutes: 30);
      final session = SessionState.initial(startingBankroll: 10000).copyWith(
        startTime: DateTime.now().subtract(const Duration(minutes: 31)),
      );
      final engine = NovaEngine.create(startingBankroll: 10000, config: config);
      final timedOutEngine = NovaEngine(
        config: config,
        session: session,
        progression: engine.progression,
        bankerTracker: engine.bankerTracker,
        playerTracker: engine.playerTracker,
        dragonCounter: engine.dragonCounter,
        handHistory: engine.handHistory,
      );

      expect(timedOutEngine.getDecision().reason, StopReason.sessionTimeLimit);
    });

    test('noSignal blocks bet after enough weak aligned history', () {
      var engine = NovaEngine.create(startingBankroll: 10000);

      // Build at least 6 hands where preferred bet is Banker but recent trend
      // is mostly Player to force weak alignment.
      for (var i = 0; i < 8; i++) {
        engine = engine.processHand(
          outcome: const PlayerOutcome(),
          didBet: false,
          betAmount: 0,
        );
      }

      final decision = engine.getDecision();
      expect(decision.shouldBet, isFalse);
      expect(decision.reason, StopReason.noSignal);
    });

    test('signal threshold can be relaxed through config', () {
      var engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(minSignalStrength: -0.2),
      );

      // 6 alternating hands → near-zero combined signal, above -0.2 but
      // below the default 0.03 threshold.
      for (var i = 0; i < 6; i++) {
        engine = engine.processHand(
          outcome: i.isEven ? const BankerOutcome() : const PlayerOutcome(),
          didBet: false,
          betAmount: 0,
        );
      }

      final decision = engine.getDecision();
      expect(decision.shouldBet, isTrue);
    });

    test('getStats uses total stake average for bet history', () {
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(
          dragon7Enabled: true,
          dragon7MinCount: 1,
        ),
      ).seeCards(List<int>.filled(6, 2));

      final afterDragon7 = engine.processHand(
        outcome: const Dragon7Outcome(),
        didBet: true,
        betAmount: 100,
        isDragon7Bet: true,
      );

      final stats = afterDragon7.getStats();

      expect(stats.totalBets, 1);
      expect(stats.avgBetSize, closeTo(200, 0.001));
    });

    test('getStats tolerates inconsistent totalBets without crashing', () {
      final base = NovaEngine.create(startingBankroll: 10000);
      final inconsistent = NovaEngine(
        config: base.config,
        session: base.session.copyWith(totalBets: 1),
        progression: base.progression,
        bankerTracker: base.bankerTracker,
        playerTracker: base.playerTracker,
        dragonCounter: base.dragonCounter,
        handHistory: const [],
      );

      final stats = inconsistent.getStats();

      expect(stats.totalBets, 1);
      expect(stats.avgBetSize, 0);
    });

    test('penetration stop uses hand history fallback when no cards were tracked', () {
      var engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(
          maxConsecutiveLosses: 100,
          maxSessionHands: 100,
          stopLossPercentage: 1.0,
        ),
      );

      for (var i = 0; i < 55; i++) {
        engine = engine.processHand(
          outcome: const TieOutcome(),
          didBet: false,
          betAmount: 0,
        );
      }

      expect(engine.currentPenetration, greaterThanOrEqualTo(0.70));
      expect(engine.getDecision().shouldBet, isFalse);
      expect(engine.getDecision().reason, StopReason.penetration);
    });

    test('updateConfig swaps progression while preserving session state', () {
      final customConfig = NovaConfig.defaultConfig().copyWith(
        progression: const [1, 2, 4, 8],
      );
      final engine = NovaEngine.create(startingBankroll: 10000).processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );

      final updated = engine.updateConfig(customConfig);

      expect(updated.config.progression, const [1, 2, 4, 8]);
      expect(updated.progression.progression, const [1, 2, 4, 8]);
      // Session values are preserved (new object, same values)
      expect(updated.session.currentBankroll, engine.session.currentBankroll);
      expect(updated.session.handsPlayed, engine.session.handsPlayed);
      expect(updated.session.totalBets, engine.session.totalBets);
      expect(updated.handHistory, same(engine.handHistory));
      expect(updated.progression.sequenceStep, engine.progression.sequenceStep);
    });

    test('BettingDecision equality is structural', () {
      const a = BettingDecision(
        shouldBet: false,
        reason: StopReason.paused,
        pauseReason: 'Break',
      );
      const b = BettingDecision(
        shouldBet: false,
        reason: StopReason.paused,
        pauseReason: 'Break',
      );

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('SessionStats equality is structural', () {
      const a = SessionStats(
        totalHands: 10,
        totalBets: 8,
        wins: 5,
        losses: 3,
        winRate: 0.625,
        sequenceCompletions: 1,
        currentStreak: 2,
        maxLossStreak: 1,
        profit: 150,
        roi: 0.015,
        avgBetSize: 125,
        bankerProbability: 0.6,
        playerProbability: 0.4,
        sessionDuration: Duration(minutes: 5),
        isPaused: false,
      );
      const b = SessionStats(
        totalHands: 10,
        totalBets: 8,
        wins: 5,
        losses: 3,
        winRate: 0.625,
        sequenceCompletions: 1,
        currentStreak: 2,
        maxLossStreak: 1,
        profit: 150,
        roi: 0.015,
        avgBetSize: 125,
        bankerProbability: 0.6,
        playerProbability: 0.4,
        sessionDuration: Duration(minutes: 5),
        isPaused: false,
      );

      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });
  });

  group('NovaEngine.resetSession', () {
    test('clears hand history and resets stats', () {
      final engineAfterHand = NovaEngine.create(startingBankroll: 10000);
      // Play one hand to produce history
      final played = engineAfterHand.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      expect(played.handHistory, isNotEmpty);

      final reset = played.resetSession();
      expect(reset.handHistory, isEmpty);
      expect(reset.session.handsPlayed, 0);
      expect(reset.session.profit, 0);
      expect(reset.session.startingBankroll, 10000);
    });

    test('preserves config after reset', () {
      final config = NovaConfig.defaultConfig().copyWith(tableMinimum: 50);
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: config,
      );
      final reset = engine.resetSession();
      expect(reset.config.tableMinimum, 50);
    });
  });

  group('NovaEngine.resetShoe', () {
    test('preserves hand history and session after shoe reset', () {
      final engineAfterHand = NovaEngine.create(startingBankroll: 10000);
      final played = engineAfterHand.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );

      final shoeReset = played.resetShoe();
      // Hand history unchanged
      expect(shoeReset.handHistory.length, played.handHistory.length);
      // Session counters unchanged
      expect(shoeReset.session.handsPlayed, played.session.handsPlayed);
    });
  });

  group('NovaEngine additional processHand paths', () {
    test('Tie outcome leaves bankroll unchanged when didBet=true', () {
      final engine = NovaEngine.create(startingBankroll: 10000);
      final result = engine.processHand(
        outcome: const TieOutcome(),
        didBet: true,
        betAmount: 100,
      );
      expect(result.session.currentBankroll, 10000);
    });

    test('Player preference: PlayerOutcome increments bankroll', () {
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(preferredBet: 'Player'),
      );
      final result = engine.processHand(
        outcome: const PlayerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      // Player odds = 1.0 → profit = 100
      expect(result.session.currentBankroll, 10100);
    });

    test('Player preference: BankerOutcome decrements bankroll', () {
      final engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(preferredBet: 'Player'),
      );
      final result = engine.processHand(
        outcome: const BankerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      expect(result.session.currentBankroll, 9900);
    });

    test('dragon7BetAmount is non-null when dragon7 enabled and count is high', () {
      final base = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(dragon7Enabled: true),
      );
      // runningCount=50, cardsSeen=200 → decksRemaining≈2.15, trueCount≈23.2 ≥ 18
      final engine = NovaEngine(
        config: base.config,
        session: base.session,
        progression: base.progression,
        bankerTracker: base.bankerTracker,
        playerTracker: base.playerTracker,
        dragonCounter: const Dragon7CardCounter(runningCount: 50, cardsSeen: 200),
        handHistory: const [],
      );
      expect(engine.dragon7BetAmount, isNotNull);
      expect(engine.dragon7BetAmount, greaterThan(0));
    });

    test('getDecision returns takeProfit when bankroll exceeds target', () {
      final config =
          NovaConfig.defaultConfig().copyWith(takeProfitPercentage: 0.10);
      final session = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 11001, // > 10000 * 1.10 = 11000
      );
      final base = NovaEngine.create(startingBankroll: 10000, config: config);
      final engine = NovaEngine(
        config: config,
        session: session,
        progression: base.progression,
        bankerTracker: base.bankerTracker,
        playerTracker: base.playerTracker,
        dragonCounter: base.dragonCounter,
        handHistory: const [],
      );
      expect(engine.getDecision().reason, StopReason.takeProfit);
    });

    test('getDecision returns noBet when bankroll is below tableMinimum', () {
      // stopLossPercentage=0.7 → threshold=1000*(1-0.7)=300; currentBankroll=400>300 → no stop loss
      final config = NovaConfig.defaultConfig().copyWith(
        stopLossPercentage: 0.7,
        tableMinimum: 500,
      );
      final session = SessionState.initial(startingBankroll: 1000).copyWith(
        currentBankroll: 400, // < tableMinimum=500
      );
      final base = NovaEngine.create(startingBankroll: 1000, config: config);
      final engine = NovaEngine(
        config: config,
        session: session,
        progression: base.progression,
        bankerTracker: base.bankerTracker,
        playerTracker: base.playerTracker,
        dragonCounter: base.dragonCounter,
        handHistory: const [],
      );
      expect(engine.getDecision().reason, StopReason.noBet);
    });
  });

  group('NovaEngine utility methods', () {
    NovaEngine freshEngine() => NovaEngine.create(startingBankroll: 10000);

    test('seeCards updates dragonCounter', () {
      final engine = freshEngine().seeCards([1, 7, 13]);
      expect(engine.dragonCounter.cardsSeen, 3);
    });

    test('updateConfig changes progression sequence', () {
      final newConfig = NovaConfig.defaultConfig().copyWith(
        progression: [1, 2, 3],
      );
      final engine = freshEngine().updateConfig(newConfig);
      expect(engine.config.progression, [1, 2, 3]);
    });

    test('pauseSession marks session as paused', () {
      final engine = freshEngine().pauseSession('test reason');
      expect(engine.session.isPaused, isTrue);
      expect(engine.session.pauseReason, 'test reason');
    });

    test('resumeSession clears paused state', () {
      final engine = freshEngine().pauseSession().resumeSession();
      expect(engine.session.isPaused, isFalse);
    });

    test('getStats with hand history computes avgBetSize', () {
      final engine = NovaEngine(
        config: NovaConfig.defaultConfig(),
        session: SessionState.initial(startingBankroll: 10000).copyWith(
          totalBets: 2,
          totalWins: 1,
          totalLosses: 1,
          handsPlayed: 2,
        ),
        progression: ProgressionManager.initial(),
        bankerTracker: const BayesianTracker(),
        playerTracker: const BayesianTracker(),
        dragonCounter: const Dragon7CardCounter(),
        handHistory: const [
          HandResult(
            handNumber: 1,
            outcome: BankerOutcome(),
            didBet: true,
            betAmount: 100,
            profit: 95,
            sequenceStepAfter: 0,
            bankrollAfter: 10095,
          ),
          HandResult(
            handNumber: 2,
            outcome: PlayerOutcome(),
            didBet: true,
            betAmount: 200,
            profit: -200,
            sequenceStepAfter: 0,
            bankrollAfter: 9895,
          ),
        ],
      );
      final stats = engine.getStats();
      expect(stats.totalBets, 2);
      expect(stats.avgBetSize, closeTo(150.0, 0.01));
    });

    test('getStats with no bets returns zero avgBetSize', () {
      final stats = freshEngine().getStats();
      expect(stats.avgBetSize, 0.0);
      expect(stats.winRate, 0.0);
    });
  });

  group('BettingDecision equality', () {
    test('identical decisions compare equal', () {
      const a = BettingDecision(shouldBet: true, betAmount: 100);
      const b = BettingDecision(shouldBet: true, betAmount: 100);
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('decisions differ when betAmount differs', () {
      const a = BettingDecision(shouldBet: true, betAmount: 100);
      const b = BettingDecision(shouldBet: true, betAmount: 200);
      expect(a, isNot(equals(b)));
    });

    test('decisions differ when shouldBet differs', () {
      const a = BettingDecision(shouldBet: true);
      const b = BettingDecision(
        shouldBet: false,
        reason: StopReason.emergencyStop,
      );
      expect(a, isNot(equals(b)));
    });
  });

  group('SessionState.copyWith pauseReason', () {
    test('can clear pauseReason explicitly with null', () {
      final paused = SessionState.initial(startingBankroll: 1000).copyWith(
        isPaused: true,
        pauseReason: 'break',
      );
      final resumed = paused.copyWith(
        isPaused: false,
        pauseReason: null,
      );

      expect(resumed.isPaused, isFalse);
      expect(resumed.pauseReason, isNull);
    });
  });
}