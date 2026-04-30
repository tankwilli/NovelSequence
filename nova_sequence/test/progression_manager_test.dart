// Unit tests for Progression Manager

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/engine/progression_manager.dart';

void main() {
  group('ProgressionManager', () {
    test('initial state is correct', () {
      final pm = ProgressionManager.initial();
      expect(pm.sequenceStep, 0);
      expect(pm.currentMultiplier, 1);
      expect(pm.consecutiveWins, 0);
      expect(pm.consecutiveLosses, 0);
    });

    test('currentMultiplier returns correct value for each step', () {
      final pm = ProgressionManager.initial();
      expect(pm.currentMultiplier, 1);
      
      final step1 = pm.processWin();
      expect(step1.currentMultiplier, 3);
      
      final step2 = step1.processWin();
      expect(step2.currentMultiplier, 2);
      
      final step3 = step2.processWin();
      expect(step3.currentMultiplier, 6);
    });

    test('processWin advances sequence', () {
      final pm = ProgressionManager.initial();
      final result = pm.processWin();
      expect(result.sequenceStep, 1);
      expect(result.consecutiveWins, 1);
    });

    test('processLoss resets sequence', () {
      final pm = ProgressionManager.initial();
      final afterWin = pm.processWin().processWin();
      expect(afterWin.sequenceStep, 2);
      
      final afterLoss = afterWin.processLoss();
      expect(afterLoss.sequenceStep, 0);
      expect(afterLoss.consecutiveLosses, 1);
    });

    test('sequence complete triggers reset', () {
      final pm = ProgressionManager.initial();
      final after4wins = pm.processWin().processWin().processWin().processWin();
      expect(after4wins.sequenceStep, 0);
      expect(after4wins.completions, 1);
    });

    test('calculateBetAmount respects table limits', () {
      final pm = ProgressionManager.initial();
      
      // Test minimum
      final bet1 = pm.calculateBetAmount(
        unitSize: 100,
        tableMinimum: 100,
        tableMaximum: 1000,
      );
      expect(bet1, 100);
      
      // Test with step 1 (3x)
      final pm2 = pm.processWin();
      final bet2 = pm2.calculateBetAmount(
        unitSize: 100,
        tableMinimum: 100,
        tableMaximum: 1000,
      );
      expect(bet2, 300);
      
      // Test cap at max
      final pm3 = pm.processWin().processWin().processWin();
      final bet3 = pm3.calculateBetAmount(
        unitSize: 500,
        tableMinimum: 100,
        tableMaximum: 1000,
      );
      expect(bet3, 1000);
    });
  });

  group('ProgressionManager extended', () {
    test('processTie keeps step and streak counters unchanged', () {
      const pm = ProgressionManager(
        sequenceStep: 2,
        completions: 1,
        consecutiveWins: 4,
        consecutiveLosses: 2,
      );

      final tied = pm.processTie();

      expect(tied.sequenceStep, pm.sequenceStep);
      expect(tied.completions, pm.completions);
      expect(tied.consecutiveWins, pm.consecutiveWins);
      expect(tied.consecutiveLosses, pm.consecutiveLosses);
      expect(tied.progression, pm.progression);
    });

    test('withSequence keeps step and completions while swapping sequence', () {
      const pm = ProgressionManager(
        sequenceStep: 2,
        completions: 3,
        consecutiveWins: 1,
        consecutiveLosses: 0,
      );
      const custom = [1, 2, 4, 8];

      final updated = pm.withSequence(custom);

      expect(updated.progression, custom);
      expect(updated.sequenceStep, pm.sequenceStep);
      expect(updated.completions, pm.completions);
      expect(updated.consecutiveWins, pm.consecutiveWins);
      expect(updated.consecutiveLosses, pm.consecutiveLosses);
    });

    test('shouldStopAfterLosses returns true when losses reach threshold', () {
      const pm = ProgressionManager(consecutiveLosses: 3);

      expect(pm.shouldStopAfterLosses(3), isTrue);
      expect(pm.shouldStopAfterLosses(2), isTrue);
      expect(pm.shouldStopAfterLosses(4), isFalse);
    });

    test('nextMultiplier peeks ahead without advancing sequence', () {
      final pm = ProgressionManager.initial();

      expect(pm.sequenceStep, 0);
      expect(pm.nextMultiplier, 3);
      expect(pm.sequenceStep, 0);

      const atEnd = ProgressionManager(sequenceStep: 3);
      expect(atEnd.nextMultiplier, 1);
      expect(atEnd.sequenceStep, 3);
    });

    test('isSequenceComplete is true only on final sequence index', () {
      const notComplete = ProgressionManager(sequenceStep: 2);
      const complete = ProgressionManager(sequenceStep: 3);

      expect(notComplete.isSequenceComplete, isFalse);
      expect(complete.isSequenceComplete, isTrue);
    });

    test('withSequence rejects empty progression', () {
      final pm = ProgressionManager.initial();

      expect(
        () => pm.withSequence(const []),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('ProgressionVariants', () {
    test('getVariant returns expected sequence for each named variant', () {
      expect(ProgressionVariants.getVariant('conservative'),
          ProgressionVariants.conservative);
      expect(ProgressionVariants.getVariant('aggressive'),
          ProgressionVariants.aggressive);
      expect(ProgressionVariants.getVariant('standard'),
          ProgressionVariants.standard);
      expect(ProgressionVariants.getVariant('goldenratio'),
          ProgressionVariants.goldenRatio);
    });

    test('names is a non-empty list of strings', () {
      expect(ProgressionVariants.names, isNotEmpty);
        expect(ProgressionVariants.names.every((name) => name.isNotEmpty), isTrue);
    });
  });

  group('ProgressionManager reset, toString, equality', () {
    test('reset returns initial state', () {
      const pm = ProgressionManager(
        sequenceStep: 3,
        completions: 5,
        consecutiveWins: 4,
        consecutiveLosses: 2,
      );
      final resetPm = pm.reset();
      expect(resetPm.sequenceStep, 0);
      expect(resetPm.completions, 0);
      expect(resetPm.consecutiveWins, 0);
      expect(resetPm.consecutiveLosses, 0);
    });

    test('toString contains step and multiplier information', () {
      const pm = ProgressionManager(sequenceStep: 1);
      final str = pm.toString();
      expect(str, contains('ProgressionManager'));
      expect(str, contains('step'));
    });

    test('identical instances compare equal', () {
      const a = ProgressionManager(
        sequenceStep: 2,
        completions: 1,
        consecutiveWins: 3,
        consecutiveLosses: 0,
      );
      const b = ProgressionManager(
        sequenceStep: 2,
        completions: 1,
        consecutiveWins: 3,
        consecutiveLosses: 0,
      );
      expect(a, equals(b));
      expect(a.hashCode, b.hashCode);
    });

    test('differs when sequenceStep differs', () {
      const a = ProgressionManager(sequenceStep: 1);
      const b = ProgressionManager(sequenceStep: 2);
      expect(a, isNot(equals(b)));
    });

    test('differs when completions differs', () {
      const a = ProgressionManager(completions: 0);
      const b = ProgressionManager(completions: 1);
      expect(a, isNot(equals(b)));
    });
  });
}
