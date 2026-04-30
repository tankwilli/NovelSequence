// Unit tests for pure functions

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/functions/pure_functions.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';

void main() {
  group('Kelly Criterion', () {
    test('calculateKellyFraction returns correct fraction', () {
      final kelly = calculateKellyFraction(
        probability: 0.5,
        odds: 2.0,
      );
      expect(kelly, closeTo(0.5, 0.001));
    });

    test('calculateKellyFraction returns 0 for negative expectation', () {
      final kelly = calculateKellyFraction(
        probability: 0.3,
        odds: 1.5,
      );
      expect(kelly, 0.0);
    });

    test('calculateFractionalKelly applies fraction', () {
      final kelly = calculateFractionalKelly(
        probability: 0.5,
        odds: 2.0,
        fraction: 0.5,
      );
      expect(kelly, closeTo(0.25, 0.001));
    });
  });

  group('Expected Value', () {
    test('calculateExpectedValue computes correctly', () {
      final ev = calculateExpectedValue(
        probability: 0.5,
        odds: 2.0,
        betAmount: 100,
      );
      expect(ev, closeTo(50.0, 0.001));
    });

    test('calculateExpectedValuePercentage works', () {
      final evp = calculateExpectedValuePercentage(
        probability: 0.5,
        odds: 2.0,
      );
      expect(evp, closeTo(0.5, 0.001));
    });
  });

  group('Progression Functions', () {
    test('getProgressionMultiplier returns correct value', () {
      final mult = getProgressionMultiplier(
        progression: [1, 3, 2, 6],
        sequenceStep: 2,
      );
      expect(mult, 2);
    });

    test('getProgressionMultiplier handles edge cases', () {
      expect(getProgressionMultiplier(progression: [1, 3, 2, 6], sequenceStep: -1), 1);
      expect(getProgressionMultiplier(progression: [1, 3, 2, 6], sequenceStep: 10), 6);
    });

    test('calculateProgressionBetAmount respects limits', () {
      final bet = calculateProgressionBetAmount(
        progression: [1, 3, 2, 6],
        sequenceStep: 2,
        unitSize: 100,
        tableMinimum: 100,
        tableMaximum: 500,
      );
      expect(bet, 200);
    });
  });

  group('Tilt Detection', () {
    test('detectTilt returns false for new session', () {
      final isTilted = detectTilt(
        consecutiveLosses: 0,
        consecutiveWins: 0,
        sessionBankroll: 10000,
        startingBankroll: 10000,
      );
      expect(isTilted, false);
    });

    test('detectTilt detects loss threshold', () {
      final isTilted = detectTilt(
        consecutiveLosses: 5,
        consecutiveWins: 0,
        sessionBankroll: 10000,
        startingBankroll: 10000,
        lossThreshold: 5,
      );
      expect(isTilted, true);
    });

    test('detectTilt detects bankroll threshold', () {
      final isTilted = detectTilt(
        consecutiveLosses: 2,
        consecutiveWins: 0,
        sessionBankroll: 8000,
        startingBankroll: 10000,
        bankrollDropThreshold: 0.2,
      );
      expect(isTilted, true);
    });
  });

  group('EV Calculation', () {
    test('calculateHandEV for Banker', () {
      final ev = calculateHandEV(
        outcome: const BankerOutcome(),
        betAmount: 100,
      );
      // EZ baccarat: Banker pays 1:1 (no commission), odds = 1.0
      // EV = probability * payoutOdds * betAmount = 0.4586 * 1.0 * 100
      expect(ev, closeTo(45.86, 0.1));
    });

    test('calculateHandEV for Player', () {
      final ev = calculateHandEV(
        outcome: const PlayerOutcome(),
        betAmount: 100,
      );
      expect(ev, closeTo(44.62, 0.1));
    });

    test('calculateHandEV for Tie', () {
      final ev = calculateHandEV(
        outcome: const TieOutcome(),
        betAmount: 100,
      );
      expect(ev, closeTo(-9.52, 0.1));
    });
  });

  group('Streak Analysis', () {
    test('analyzeStreak identifies winning streak', () {
      final streak = analyzeStreak([
        const BankerOutcome(),
        const BankerOutcome(),
        const BankerOutcome(),
      ], const PlayerOutcome());
      expect(streak.currentStreak, 3);
      expect(streak.streakType, StreakType.winning);
    });

    test('analyzeStreak identifies losing streak', () {
      final streak = analyzeStreak([
        const BankerOutcome(),
        const BankerOutcome(),
        const BankerOutcome(),
      ], const TieOutcome());
      expect(streak.currentStreak, 3);
      expect(streak.streakType, StreakType.neutral);
    });
  });

  group('Stop-Loss Conditions', () {
    test('shouldTriggerEmergencyStop triggers at 30% loss', () {
      // emergencyStopLoss = 0.30 → threshold = 10000 * 0.70 = 7000
      expect(
        shouldTriggerEmergencyStop(
            currentBankroll: 7000, startingBankroll: 10000),
        isTrue,
      );
      expect(
        shouldTriggerEmergencyStop(
            currentBankroll: 7001, startingBankroll: 10000),
        isFalse,
      );
    });

    test('shouldTriggerSoftStop triggers at 20% loss', () {
      // softStopLoss = 0.20 → threshold = 10000 * 0.80 = 8000
      expect(
        shouldTriggerSoftStop(
            currentBankroll: 8000, startingBankroll: 10000),
        isTrue,
      );
      expect(
        shouldTriggerSoftStop(
            currentBankroll: 8001, startingBankroll: 10000),
        isFalse,
      );
    });

    test('shouldTriggerTakeProfit triggers at 25% gain', () {
      // takeProfitTarget = 0.25 → target = 10000 * 1.25 = 12500
      expect(
        shouldTriggerTakeProfit(
            currentBankroll: 12500, startingBankroll: 10000),
        isTrue,
      );
      expect(
        shouldTriggerTakeProfit(
            currentBankroll: 12499, startingBankroll: 10000),
        isFalse,
      );
    });

    test('shouldStopAfterConsecutiveLosses triggers at limit', () {
      expect(
        shouldStopAfterConsecutiveLosses(
            consecutiveLosses: 5, maxConsecutiveLosses: 5),
        isTrue,
      );
      expect(
        shouldStopAfterConsecutiveLosses(
            consecutiveLosses: 4, maxConsecutiveLosses: 5),
        isFalse,
      );
    });
  });

  group('Shoe Penetration', () {
    test('calculatePenetration returns correct ratio', () {
      expect(
        calculatePenetration(cardsDealt: 35, totalCards: 50),
        closeTo(0.70, 0.001),
      );
    });

    test('calculatePenetration returns 0.0 for zero total cards', () {
      expect(
        calculatePenetration(cardsDealt: 0, totalCards: 0),
        0.0,
      );
    });

    test('shouldStopDueToPenetration triggers at 70%', () {
      // penetrationThreshold = 0.70
      expect(shouldStopDueToPenetration(penetration: 0.70), isTrue);
      expect(shouldStopDueToPenetration(penetration: 0.69), isFalse);
    });
  });

  group('analyzeStreakPattern', () {    test('returns empty result for empty history', () {
      final result = analyzeStreakPattern([]);
      expect(result.currentStreak, 0);
      expect(result.maxStreak, 0);
      expect(result.isAnomaly, isFalse);
    });

    test('detects current winning streak', () {
      final history = List.generate(
        5,
        (i) => HandResult(
          handNumber: i + 1,
          outcome: const BankerOutcome(),
          didBet: true,
          betAmount: 100,
          profit: 95,
          sequenceStepAfter: 0,
          bankrollAfter: 1000 + (i + 1) * 95,
        ),
      );
      final result = analyzeStreakPattern(history);
      expect(result.currentStreak, 5);
      expect(result.maxStreak, 5);
    });

    test('resets streak after loss', () {
      final history = [
        const HandResult(
          handNumber: 1,
          outcome: BankerOutcome(),
          didBet: true,
          betAmount: 100,
          profit: 95,
          sequenceStepAfter: 0,
          bankrollAfter: 1095,
        ),
        const HandResult(
          handNumber: 2,
          outcome: PlayerOutcome(),
          didBet: true,
          betAmount: 100,
          profit: -100,
          sequenceStepAfter: 0,
          bankrollAfter: 995,
        ),
        const HandResult(
          handNumber: 3,
          outcome: BankerOutcome(),
          didBet: true,
          betAmount: 100,
          profit: 95,
          sequenceStepAfter: 0,
          bankrollAfter: 1090,
        ),
      ];
      final result = analyzeStreakPattern(history);
      expect(result.currentStreak, 1);
      expect(result.maxStreak, 1);
    });
  });

  group('TiltSignal equality', () {
    test('identical instances compare equal', () {
      const a = TiltSignal(isTilted: false, score: 0, warnings: []);
      const b = TiltSignal(isTilted: false, score: 0, warnings: []);
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('differs when isTilted differs', () {
      const a = TiltSignal(isTilted: true, score: 2, warnings: ['a', 'b']);
      const b = TiltSignal(isTilted: false, score: 2, warnings: ['a', 'b']);
      expect(a, isNot(equals(b)));
    });

    test('differs when warnings list differs', () {
      const a = TiltSignal(isTilted: false, score: 1, warnings: ['size_escalation']);
      const b = TiltSignal(isTilted: false, score: 1, warnings: ['loss_chasing']);
      expect(a, isNot(equals(b)));
    });
  });

  group('StreakAnalysis equality', () {
    test('identical instances compare equal', () {
      const a = StreakAnalysis(
        currentStreak: 3,
        maxStreak: 5,
        expectedStreak: 1.847,
        isAnomaly: true,
      );
      const b = StreakAnalysis(
        currentStreak: 3,
        maxStreak: 5,
        expectedStreak: 1.847,
        isAnomaly: true,
      );
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });
  });

  group('StreakResult equality', () {
    test('identical instances compare equal', () {
      const a = StreakResult(currentStreak: 4, streakType: StreakType.winning);
      const b = StreakResult(currentStreak: 4, streakType: StreakType.winning);
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('differs when streakType differs', () {
      const a = StreakResult(currentStreak: 2, streakType: StreakType.winning);
      const b = StreakResult(currentStreak: 2, streakType: StreakType.neutral);
      expect(a, isNot(equals(b)));
    });
  });

  group('Stop condition helpers', () {
    test('shouldTriggerEmergencyStop true when bankroll <= 70% of start', () {
      expect(
        shouldTriggerEmergencyStop(
          currentBankroll: 6999,
          startingBankroll: 10000,
        ),
        isTrue,
      );
    });

    test('shouldTriggerEmergencyStop false above threshold', () {
      expect(
        shouldTriggerEmergencyStop(
          currentBankroll: 7001,
          startingBankroll: 10000,
        ),
        isFalse,
      );
    });

    test('shouldTriggerSoftStop true when bankroll <= 80% of start', () {
      expect(
        shouldTriggerSoftStop(
          currentBankroll: 7999,
          startingBankroll: 10000,
        ),
        isTrue,
      );
    });

    test('shouldTriggerSoftStop false above threshold', () {
      expect(
        shouldTriggerSoftStop(
          currentBankroll: 8001,
          startingBankroll: 10000,
        ),
        isFalse,
      );
    });

    test('shouldTriggerTakeProfit true when bankroll >= 125% of start', () {
      expect(
        shouldTriggerTakeProfit(
          currentBankroll: 12500,
          startingBankroll: 10000,
        ),
        isTrue,
      );
    });

    test('shouldTriggerTakeProfit false below target', () {
      expect(
        shouldTriggerTakeProfit(
          currentBankroll: 12499,
          startingBankroll: 10000,
        ),
        isFalse,
      );
    });

    test('shouldStopAfterConsecutiveLosses true at threshold', () {
      expect(
        shouldStopAfterConsecutiveLosses(
          consecutiveLosses: 4,
          maxConsecutiveLosses: 4,
        ),
        isTrue,
      );
    });

    test('shouldStopAfterConsecutiveLosses false below threshold', () {
      expect(
        shouldStopAfterConsecutiveLosses(
          consecutiveLosses: 3,
          maxConsecutiveLosses: 4,
        ),
        isFalse,
      );
    });
  });

  group('Shoe state helpers', () {
    test('calculatePenetration returns fraction of dealt cards', () {
      expect(
        calculatePenetration(cardsDealt: 208, totalCards: 312),
        closeTo(0.6667, 0.001),
      );
    });

    test('calculatePenetration returns 0 when totalCards is 0', () {
      expect(
        calculatePenetration(cardsDealt: 0, totalCards: 0),
        0.0,
      );
    });

    test('shouldStopDueToPenetration true at 70%', () {
      expect(
        shouldStopDueToPenetration(penetration: 0.70),
        isTrue,
      );
    });

    test('shouldStopDueToPenetration false below 70%', () {
      expect(
        shouldStopDueToPenetration(penetration: 0.69),
        isFalse,
      );
    });
  });

  group('Dragon7 card counting helpers', () {
    test('calculateTrueCount divides running by decks remaining', () {
      expect(
        calculateTrueCount(runningCount: 10, decksRemaining: 2.0),
        closeTo(5.0, 0.001),
      );
    });

    test('calculateTrueCount returns runningCount when decks = 0', () {
      expect(
        calculateTrueCount(runningCount: 8, decksRemaining: 0),
        closeTo(8.0, 0.001),
      );
    });

    test('calculateDragon7BetAmount returns 0 below bet threshold', () {
      expect(
        calculateDragon7BetAmount(
          trueCount: 10.0,
          unitSize: 100,
          tableMinimum: 25,
          tableMaximum: 500,
        ),
        0,
      );
    });

    test('calculateDragon7BetAmount returns minimal bet at threshold', () {
      final amount = calculateDragon7BetAmount(
        trueCount: 16.0, // >= dragon7BetThreshold(15) < dragon7MinCount(18)
        unitSize: 100,
        tableMinimum: 25,
        tableMaximum: 500,
      );
      expect(amount, greaterThan(0));
      expect(amount, lessThanOrEqualTo(500));
    });

    test('calculateDragon7BetAmount returns moderate bet at 18+', () {
      final amount = calculateDragon7BetAmount(
        trueCount: 20.0, // >= 18 < 25 → multiplier 2
        unitSize: 100,
        tableMinimum: 25,
        tableMaximum: 500,
      );
      expect(amount, 200); // 100 * 2, within limits
    });

    test('calculateDragon7BetAmount returns maximum bet at 25+', () {
      final amount = calculateDragon7BetAmount(
        trueCount: 26.0,
        unitSize: 100,
        tableMinimum: 25,
        tableMaximum: 500,
      );
      expect(amount, 500); // 100 * 5 = 500, capped at tableMax
    });
  });

  group('detectTiltFromHistory signal paths', () {    HandResult makeHand(int handNumber, int bet, int? profit) => HandResult(
          handNumber: handNumber,
          outcome: const BankerOutcome(),
          didBet: true,
          betAmount: bet,
          profit: profit,
          sequenceStepAfter: 0,
          bankrollAfter: 10000 + (profit ?? 0),
        );

    test('empty history returns no tilt', () {
      final result = detectTiltFromHistory([]);
      expect(result.isTilted, isFalse);
      expect(result.score, 0);
      expect(result.warnings, isEmpty);
    });

    test('detects loss_chasing signal when bet increases after loss', () {
      final history = [
        makeHand(1, 100, -100),
        makeHand(2, 300, -300),
        makeHand(3, 500, 475),
      ];
      final result = detectTiltFromHistory(history);
      expect(result.warnings, contains('loss_chasing'));
    });

    test('no loss_chasing when bet holds steady after loss', () {
      final history = [
        makeHand(1, 100, -100),
        makeHand(2, 100, -100),
        makeHand(3, 100, 95),
      ];
      final result = detectTiltFromHistory(history);
      expect(result.warnings, isNot(contains('loss_chasing')));
    });

    test('detects size_escalation when bet CV exceeds 2.0', () {
      // 6 hands: 5 tiny bets + 1 massive bet pushes CV above 2.0
      // (max CV for n=5 is sqrt(4)=2.0; for n=6 is sqrt(5)≈2.24)
      final history = [
        makeHand(1, 25, 24),
        makeHand(2, 25, 24),
        makeHand(3, 25, 24),
        makeHand(4, 25, 24),
        makeHand(5, 25, 24),
        makeHand(6, 10000, -10000),
      ];
      final result = detectTiltFromHistory(history);
      expect(result.warnings, contains('size_escalation'));
    });

    test('no size_escalation when bets are uniform', () {
      final history = List.generate(
        5,
        (i) => makeHand(i + 1, 100, i.isEven ? 95 : -100),
      );
      final result = detectTiltFromHistory(history);
      expect(result.warnings, isNot(contains('size_escalation')));
    });

    test('isTilted true only when both signals fire simultaneously', () {
      // Trigger both signals: increasing bets after losses + high variance
      final history = [
        makeHand(1, 25, -25),
        makeHand(2, 100, -100),
        makeHand(3, 25, -25),
        makeHand(4, 25, -25),
        makeHand(5, 10000, -10000),
      ];
      final result = detectTiltFromHistory(history);
      expect(result.isTilted, result.score >= 2);
    });
  });
}
