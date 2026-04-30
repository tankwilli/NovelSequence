// Unit tests for Riverpod providers in app.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/domain/training/tutorial_system.dart';

void main() {
  // ---------------------------------------------------------------------------
  // TutorialNotifier
  // ---------------------------------------------------------------------------
  group('TutorialNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('initial state: not active, welcome step, not completed', () {
      final state = container.read(tutorialProvider);
      expect(state.isActive, isFalse);
      expect(state.currentStep, TutorialStep.welcome);
      expect(state.hasCompletedTutorial, isFalse);
    });

    test('startTutorial sets isActive=true and resets to welcome', () {
      final notifier = container.read(tutorialProvider.notifier);
      notifier.startTutorial();
      final state = container.read(tutorialProvider);
      expect(state.isActive, isTrue);
      expect(state.currentStep, TutorialStep.welcome);
    });

    test('nextStep advances through all tutorial steps', () {
      final notifier = container.read(tutorialProvider.notifier);
      notifier.startTutorial();

      const steps = TutorialStep.values;
      for (int i = 0; i < steps.length - 1; i++) {
        expect(container.read(tutorialProvider).currentStep, steps[i]);
        notifier.nextStep();
      }
    });

    test('nextStep on last step marks tutorial complete and sets isActive=false', () {
      final notifier = container.read(tutorialProvider.notifier);
      notifier.startTutorial();

      // Advance past all steps; the call on the last step triggers completion
      for (int i = 0; i < TutorialStep.values.length; i++) {
        notifier.nextStep();
      }

      final state = container.read(tutorialProvider);
      expect(state.isActive, isFalse);
      expect(state.hasCompletedTutorial, isTrue);
    });

    test('skipTutorial sets isActive=false and hasCompletedTutorial=true', () {
      final notifier = container.read(tutorialProvider.notifier);
      notifier.startTutorial();
      notifier.skipTutorial();

      final state = container.read(tutorialProvider);
      expect(state.isActive, isFalse);
      expect(state.hasCompletedTutorial, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // NovaEngineNotifier
  // ---------------------------------------------------------------------------
  group('NovaEngineNotifier', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('initial engine starts with 10000 bankroll', () {
      final engine = container.read(novaEngineProvider);
      expect(engine.session.startingBankroll, 10000);
      expect(engine.session.currentBankroll, 10000);
    });

    test('startSession creates engine with given bankroll', () {
      final notifier = container.read(novaEngineProvider.notifier);
      notifier.startSession(bankroll: 5000);
      final engine = container.read(novaEngineProvider);
      expect(engine.session.startingBankroll, 5000);
      expect(engine.session.currentBankroll, 5000);
    });

    test('processHand when shouldBet=true advances hand count', () {
      final notifier = container.read(novaEngineProvider.notifier);
      notifier.startSession(bankroll: 10000);

      final before = container.read(novaEngineProvider);
      notifier.processHand(const BankerOutcome());
      final after = container.read(novaEngineProvider);

      // Only fires if decision.shouldBet is true — the engine decides
      if (before.getDecision().shouldBet) {
        expect(after.session.handsPlayed, greaterThan(before.session.handsPlayed));
      } else {
        expect(after.session.handsPlayed, before.session.handsPlayed);
      }
    });

    test('pauseSession marks session as paused', () {
      final notifier = container.read(novaEngineProvider.notifier);
      notifier.pauseSession('test pause');
      final engine = container.read(novaEngineProvider);
      expect(engine.session.isPaused, isTrue);
    });

    test('resumeSession marks session as not paused', () {
      final notifier = container.read(novaEngineProvider.notifier);
      notifier.pauseSession();
      notifier.resumeSession();
      final engine = container.read(novaEngineProvider);
      expect(engine.session.isPaused, isFalse);
    });

    test('updateConfig changes config', () {
      final notifier = container.read(novaEngineProvider.notifier);
      final newConfig = NovaConfig.defaultConfig().copyWith(tableMinimum: 50);
      notifier.updateConfig(newConfig);
      expect(container.read(novaEngineProvider).config.tableMinimum, 50);
    });

    test('resetSession clears hand history', () {
      final notifier = container.read(novaEngineProvider.notifier);
      // Play a hand first to have something to clear
      notifier.processHand(const BankerOutcome());
      notifier.resetSession();
      expect(container.read(novaEngineProvider).handHistory, isEmpty);
    });

    test('resetShoe preserves hand history', () {
      final notifier = container.read(novaEngineProvider.notifier);
      notifier.processHand(const BankerOutcome());
      final before = container.read(novaEngineProvider).session.handsPlayed;
      notifier.resetShoe();
      final after = container.read(novaEngineProvider).session.handsPlayed;
      expect(after, before);
    });

    test('seeCards updates dragon counter', () {
      final notifier = container.read(novaEngineProvider.notifier);
      final before = container.read(novaEngineProvider).dragonCounter.cardsSeen;
      notifier.seeCards([2, 3, 4]);
      final after = container.read(novaEngineProvider).dragonCounter.cardsSeen;
      expect(after, before + 3);
    });
  });

  // ---------------------------------------------------------------------------
  // Simple StateProviders
  // ---------------------------------------------------------------------------
  group('SimpleStateProviders', () {
    late ProviderContainer container;

    setUp(() => container = ProviderContainer());
    tearDown(() => container.dispose());

    test('simulationResultsProvider initial state is null', () {
      expect(container.read(simulationResultsProvider), isNull);
    });

    test('currentScreenProvider initial state is 0 (dashboard)', () {
      expect(container.read(currentScreenProvider), 0);
    });

    test('currentScreenProvider can be updated', () {
      container.read(currentScreenProvider.notifier).state = 2;
      expect(container.read(currentScreenProvider), 2);
    });
  });
}
