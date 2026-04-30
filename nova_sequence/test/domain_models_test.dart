// Unit tests for NOVA Sequence domain models

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/core/constants/game_constants.dart';

void main() {
  group('HandOutcome', () {
    test('BankerOutcome has correct probability', () {
      const outcome = BankerOutcome();
      expect(outcome.name, 'Banker');
      expect(outcome.probability, closeTo(0.4586, 0.001));
        expect(outcome.payoutOdds, 1.0); // EZ / no-commission baccarat pays 1:1
    });

    test('PlayerOutcome has correct probability', () {
      const outcome = PlayerOutcome();
      expect(outcome.name, 'Player');
      expect(outcome.probability, closeTo(0.4462, 0.001));
      expect(outcome.payoutOdds, 1.0);
    });

    test('TieOutcome has zero payout', () {
      const outcome = TieOutcome();
      expect(outcome.name, 'Tie');
      expect(outcome.probability, closeTo(0.0952, 0.001));
      expect(outcome.payoutOdds, 0.0);
    });

    test('Dragon7Outcome has correct payout', () {
      const outcome = Dragon7Outcome();
      expect(outcome.name, 'Dragon 7');
      expect(outcome.payoutOdds, 40.0);
    });
  });

  group('HandResult', () {
    test('creates result with all fields', () {
      const outcome = BankerOutcome();
      const result = HandResult(
        handNumber: 1,
        outcome: outcome,
        didBet: true,
        betAmount: 100,
        profit: 95,
        sequenceStepAfter: 1,
        bankrollAfter: 10095,
      );
      expect(result.handNumber, 1);
      expect(result.didBet, true);
      expect(result.profit, 95);
    });
  });

  group('NovaConfig', () {
    test('default config has correct values', () {
      final config = NovaConfig.defaultConfig();
      expect(config.tableMinimum, 25);
      expect(config.tableMaximum, 2000);
      expect(config.dragon7Enabled, false);
      expect(config.stopLossPercentage, GameConstants.softStopLoss);
      expect(config.minSignalStrength, closeTo(0.03, 0.0001));
    });

    test('custom config works', () {
      final config = NovaConfig.defaultConfig().copyWith(
        tableMinimum: 50,
        tableMaximum: 5000,
        dragon7Enabled: false,
      );
      expect(config.tableMinimum, 50);
      expect(config.tableMaximum, 5000);
      expect(config.dragon7Enabled, false);
    });
  });

  group('HandResult value equality', () {
    test('identical fields compare equal', () {
      const a = HandResult(
        handNumber: 1,
        outcome: BankerOutcome(),
        didBet: true,
        betAmount: 100,
        profit: 95,
        sequenceStepAfter: 0,
        bankrollAfter: 10095,
      );
      const b = HandResult(
        handNumber: 1,
        outcome: BankerOutcome(),
        didBet: true,
        betAmount: 100,
        profit: 95,
        sequenceStepAfter: 0,
        bankrollAfter: 10095,
      );
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('differs when any field differs', () {
      const a = HandResult(
        handNumber: 1,
        outcome: BankerOutcome(),
        didBet: true,
        betAmount: 100,
        profit: 95,
        sequenceStepAfter: 0,
        bankrollAfter: 10095,
      );
      const b = HandResult(
        handNumber: 2,
        outcome: BankerOutcome(),
        didBet: true,
        betAmount: 100,
        profit: 95,
        sequenceStepAfter: 0,
        bankrollAfter: 10095,
      );
      expect(a, isNot(equals(b)));
    });

    test('totalStake excludes null dragon7 bet', () {
      const result = HandResult(
        handNumber: 1,
        outcome: BankerOutcome(),
        didBet: true,
        betAmount: 100,
        sequenceStepAfter: 0,
        bankrollAfter: 10095,
      );
      expect(result.totalStake, 100);
    });

    test('totalStake includes dragon7 bet when present', () {
      const result = HandResult(
        handNumber: 1,
        outcome: Dragon7Outcome(),
        didBet: true,
        betAmount: 100,
        dragon7BetAmount: 25,
        dragon7Hit: true,
        profit: 1025,
        sequenceStepAfter: 0,
        bankrollAfter: 11025,
      );
      expect(result.totalStake, 125);
    });
  });

  group('ShoeState value equality', () {
    test('identical fields compare equal', () {
      const a = ShoeState(
        cardsDealt: 30,
        totalCards: 416,
        runningCount: 2,
        trueCount: 0.5,
        penetration: 0.072,
        isShuffling: false,
      );
      const b = ShoeState(
        cardsDealt: 30,
        totalCards: 416,
        runningCount: 2,
        trueCount: 0.5,
        penetration: 0.072,
        isShuffling: false,
      );
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('differs when isShuffling differs', () {
      const a = ShoeState(
        cardsDealt: 30,
        totalCards: 416,
        runningCount: 2,
        trueCount: 0.5,
        penetration: 0.072,
        isShuffling: false,
      );
      const b = ShoeState(
        cardsDealt: 30,
        totalCards: 416,
        runningCount: 2,
        trueCount: 0.5,
        penetration: 0.072,
        isShuffling: true,
      );
      expect(a, isNot(equals(b)));
    });
  });

  group('SessionState', () {
    test('initial state has correct values', () {
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.startingBankroll, 10000);
      expect(state.currentBankroll, 10000);
      expect(state.profit, 0);
      expect(state.handsPlayed, 0);
      expect(state.sequenceStep, 0);
    });

    test('profit calculated correctly', () {
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.profit, 0);
    });

    test('bankrollPercentage reflects current vs starting', () {
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 8000,
      );
      expect(state.bankrollPercentage, closeTo(0.8, 0.0001));
    });

    test('tableSafeMaximum clamps to table limits', () {
      final config = NovaConfig.defaultConfig().copyWith(
        tableMinimum: 25,
        tableMaximum: 2000,
        maxBetPercentage: 0.1,
      );
      // 10000 * 0.10 = 1000, within [25, 2000] → 1000
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.tableSafeMaximum(config), 1000);
    });

    test('tableSafeMaximum floored to tableMinimum when bankroll too low', () {
      final config = NovaConfig.defaultConfig().copyWith(
        tableMinimum: 100,
        tableMaximum: 2000,
        maxBetPercentage: 0.01,
      );
      // 500 * 0.01 = 5, clamped up to tableMinimum 100
      final state = SessionState.initial(startingBankroll: 500);
      expect(state.tableSafeMaximum(config), 100);
    });

    test('unitSizeForConfig returns percentage of bankroll', () {
      final config = NovaConfig.defaultConfig().copyWith(
        baseUnitPercentage: 0.01,
        maxBetPercentage: 0.10,
        tableMinimum: 25,
        tableMaximum: 2000,
      );
      // 10000 * 0.01 = 100, tableSafeMaximum = 1000 → clamped: 100
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.unitSizeForConfig(config), 100);
    });

    test('hasReachedHandLimit true at threshold', () {
      final config = NovaConfig.defaultConfig().copyWith(maxSessionHands: 80);
      final state = SessionState.initial(startingBankroll: 10000)
          .copyWith(handsPlayed: 80);
      expect(state.hasReachedHandLimit(config), isTrue);
    });

    test('hasReachedHandLimit false below threshold', () {
      final config = NovaConfig.defaultConfig().copyWith(maxSessionHands: 80);
      final state = SessionState.initial(startingBankroll: 10000)
          .copyWith(handsPlayed: 79);
      expect(state.hasReachedHandLimit(config), isFalse);
    });

    test('hasReachedTimeLimit true when session is old enough', () {
      final config = NovaConfig.defaultConfig().copyWith(maxSessionMinutes: 1);
      // Start time 5 minutes ago to guarantee elapsedMinutes > 1
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        startTime: DateTime.now().subtract(const Duration(minutes: 5)),
      );
      expect(state.hasReachedTimeLimit(config), isTrue);
    });

    test('hasReachedTimeLimit false for fresh session', () {
      final config = NovaConfig.defaultConfig().copyWith(maxSessionMinutes: 180);
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.hasReachedTimeLimit(config), isFalse);
    });

    test('shouldStopForConfig true when hand limit reached', () {
      final config = NovaConfig.defaultConfig().copyWith(maxSessionHands: 80);
      final state = SessionState.initial(startingBankroll: 10000)
          .copyWith(handsPlayed: 80);
      expect(state.shouldStopForConfig(config), isTrue);
    });

    test('shouldStopForConfig false when no condition met', () {
      final config = NovaConfig.defaultConfig();
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.shouldStopForConfig(config), isFalse);
    });

    test('shouldTakeProfitForConfig true at profit target', () {
      final config = NovaConfig.defaultConfig().copyWith(takeProfitPercentage: 0.25);
      // Target = 10000 * 1.25 = 12500; bankroll = 12500 → hit
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 12500,
      );
      expect(state.shouldTakeProfitForConfig(config), isTrue);
    });

    test('shouldTakeProfitForConfig false below profit target', () {
      final config = NovaConfig.defaultConfig().copyWith(takeProfitPercentage: 0.25);
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 12499,
      );
      expect(state.shouldTakeProfitForConfig(config), isFalse);
    });

    test('shouldStop true when bankroll hits emergencyStopLoss threshold', () {
      // emergencyStopLoss = 0.30 → threshold = 1 - 0.30 = 0.70
      // bankrollPercentage ≤ 0.70 triggers shouldStop
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 7000,
      );
      expect(state.shouldStop, isTrue);
    });

    test('shouldStop false when bankroll is healthy', () {
      final state = SessionState.initial(startingBankroll: 10000);
      expect(state.shouldStop, isFalse);
    });

    test('shouldTakeProfit true at takeProfitTarget', () {
      // takeProfitTarget = 0.25 → 10000 * 1.25 = 12500
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 12500,
      );
      expect(state.shouldTakeProfit, isTrue);
    });

    test('shouldTakeProfit false below target', () {
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        currentBankroll: 12499,
      );
      expect(state.shouldTakeProfit, isFalse);
    });

    test('elapsedDuration increases over time', () {
      final state = SessionState.initial(startingBankroll: 10000).copyWith(
        startTime: DateTime.now().subtract(const Duration(minutes: 30)),
      );
      expect(state.elapsedDuration.inMinutes, greaterThanOrEqualTo(30));
      expect(state.elapsedMinutes, greaterThanOrEqualTo(30));
    });
  });

  group('NovaConfig equality and copyWith', () {
    test('two defaultConfig instances compare equal', () {
      final a = NovaConfig.defaultConfig();
      final b = NovaConfig.defaultConfig();
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('configs differ when tableMinimum differs', () {
      final a = NovaConfig.defaultConfig();
      final b = NovaConfig.defaultConfig().copyWith(tableMinimum: 50);
      expect(a, isNot(equals(b)));
    });

    test('copyWith normalises preferredBet to title case', () {
      final config = NovaConfig.defaultConfig().copyWith(preferredBet: 'player');
      expect(config.preferredBet, 'Player');
    });

    test('copyWith preserves existing preferredBet when empty string passed', () {
      final config = NovaConfig.defaultConfig().copyWith(preferredBet: '');
      // Empty string → keeps existing 'Banker'
      expect(config.preferredBet, 'Banker');
    });

    test('copyWith clamps invalid config values to safe ranges', () {
      final base = NovaConfig.defaultConfig();
      final config = base.copyWith(
        baseUnitPercentage: -1,
        maxBetPercentage: 100,
        stopLossPercentage: 0.999,
        takeProfitPercentage: -4,
        tableMinimum: 500,
        tableMaximum: 25,
        maxConsecutiveLosses: 0,
        maxSessionHands: 0,
        maxSessionMinutes: 0,
        dragon7MinCount: -5,
        minSignalStrength: 9,
      );

      expect(config.baseUnitPercentage, closeTo(0.001, 0.0001));
      expect(config.maxBetPercentage, closeTo(1.0, 0.0001));
      expect(config.stopLossPercentage, closeTo(0.95, 0.0001));
      expect(config.takeProfitPercentage, closeTo(0.01, 0.0001));
      expect(config.tableMinimum, 500);
      expect(config.tableMaximum, 500);
      expect(config.maxConsecutiveLosses, 1);
      expect(config.maxSessionHands, 1);
      expect(config.maxSessionMinutes, 1);
      expect(config.dragon7MinCount, 0);
      expect(config.minSignalStrength, closeTo(0.5, 0.0001));
    });
  });
}
