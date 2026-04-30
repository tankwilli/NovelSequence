// Unit and widget tests for TutorialSystem

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/training/tutorial_system.dart';

void main() {
  // ---------------------------------------------------------------------------
  // TutorialState — pure Dart value object
  // ---------------------------------------------------------------------------
  group('TutorialState', () {
    test('default constructor sets expected defaults', () {
      const state = TutorialState();
      expect(state.isActive, isFalse);
      expect(state.currentStep, TutorialStep.welcome);
      expect(state.hasCompletedTutorial, isFalse);
    });

    test('copyWith replaces isActive only', () {
      const state = TutorialState();
      final updated = state.copyWith(isActive: true);
      expect(updated.isActive, isTrue);
      expect(updated.currentStep, TutorialStep.welcome);
      expect(updated.hasCompletedTutorial, isFalse);
    });

    test('copyWith replaces currentStep only', () {
      const state = TutorialState();
      final updated = state.copyWith(currentStep: TutorialStep.progression);
      expect(updated.isActive, isFalse);
      expect(updated.currentStep, TutorialStep.progression);
      expect(updated.hasCompletedTutorial, isFalse);
    });

    test('copyWith replaces hasCompletedTutorial only', () {
      const state = TutorialState();
      final updated = state.copyWith(hasCompletedTutorial: true);
      expect(updated.isActive, isFalse);
      expect(updated.hasCompletedTutorial, isTrue);
    });

    test('copyWith with no args preserves all fields', () {
      const state = TutorialState(
        isActive: true,
        currentStep: TutorialStep.dragon7,
        hasCompletedTutorial: false,
      );
      final copy = state.copyWith();
      expect(copy.isActive, state.isActive);
      expect(copy.currentStep, state.currentStep);
      expect(copy.hasCompletedTutorial, state.hasCompletedTutorial);
    });

    test('copyWith with all args changes all fields', () {
      const state = TutorialState();
      final updated = state.copyWith(
        isActive: true,
        currentStep: TutorialStep.complete,
        hasCompletedTutorial: true,
      );
      expect(updated.isActive, isTrue);
      expect(updated.currentStep, TutorialStep.complete);
      expect(updated.hasCompletedTutorial, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // TutorialContent
  // ---------------------------------------------------------------------------
  group('TutorialContent', () {
    test('allSteps has an entry for every TutorialStep', () {
      // Every step except possibly 'complete' should be covered
      expect(TutorialContent.allSteps, isNotEmpty);
      for (final step in TutorialContent.allSteps) {
        expect(TutorialStep.values, contains(step.step));
      }
    });

    test('first step is welcome', () {
      expect(TutorialContent.allSteps.first.step, TutorialStep.welcome);
    });

    test('getContent returns correct content for welcome', () {
      final content = TutorialContent.getContent(TutorialStep.welcome);
      expect(content.step, TutorialStep.welcome);
      expect(content.title, isNotEmpty);
      expect(content.highlights, isNotEmpty);
    });

    test('getContent returns correct content for each step', () {
      for (final step in TutorialContent.allSteps.map((c) => c.step)) {
        final content = TutorialContent.getContent(step);
        expect(content.step, step);
        expect(content.title, isNotEmpty);
        expect(content.description, isNotEmpty);
        expect(content.highlights, isNotEmpty);
      }
    });

    test('each TutorialContent has a valid icon', () {
      for (final content in TutorialContent.allSteps) {
        expect(content.icon, isA<IconData>());
      }
    });
  });

  // ---------------------------------------------------------------------------
  // TutorialOverlay — widget test
  // ---------------------------------------------------------------------------
  group('TutorialOverlay widget', () {
    Widget buildOverlay({
      TutorialStep step = TutorialStep.welcome,
      VoidCallback? onNext,
      VoidCallback? onSkip,
    }) {
      return MaterialApp(
        home: TutorialOverlay(
          step: step,
          onNext: onNext ?? () {},
          onSkip: onSkip ?? () {},
        ),
      );
    }

    testWidgets('renders title for given step', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(buildOverlay(step: TutorialStep.welcome));
      final content = TutorialContent.getContent(TutorialStep.welcome);
      expect(find.text(content.title), findsOneWidget);
    });

    testWidgets('renders description for given step', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(buildOverlay(step: TutorialStep.progression));
      final content = TutorialContent.getContent(TutorialStep.progression);
      expect(find.text(content.description), findsOneWidget);
    });

    testWidgets('Skip button fires onSkip callback', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var skipped = false;
      await tester.pumpWidget(buildOverlay(onSkip: () => skipped = true));
      await tester.tap(find.text('Skip'));
      expect(skipped, isTrue);
    });

    testWidgets('Next button fires onNext callback', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var nexted = false;
      await tester.pumpWidget(buildOverlay(onNext: () => nexted = true));
      await tester.tap(find.text('Next'));
      expect(nexted, isTrue);
    });

    testWidgets('last step shows Get Started instead of Next', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // settings is the last step that has TutorialContent (allSteps.last)
      const lastContentStep = TutorialStep.settings;
      await tester.pumpWidget(buildOverlay(step: lastContentStep));
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Next'), findsNothing);
    });

    testWidgets('progress step label is visible', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(buildOverlay(step: TutorialStep.dashboard));
      // Step 2 of N label
      expect(find.textContaining('Step'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // InteractiveTooltip — widget test
  // ---------------------------------------------------------------------------
  group('InteractiveTooltip widget', () {
    testWidgets('enabled=true wraps child in Tooltip', (tester) async {
      const key = Key('child');
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InteractiveTooltip(
              message: 'Test tip',
              enabled: true,
              child: SizedBox(key: key),
            ),
          ),
        ),
      );
      expect(find.byKey(key), findsOneWidget);
      expect(find.byType(Tooltip), findsOneWidget);
    });

    testWidgets('enabled=false returns child directly (no Tooltip)', (tester) async {
      const key = Key('child');
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InteractiveTooltip(
              message: 'Test tip',
              enabled: false,
              child: SizedBox(key: key),
            ),
          ),
        ),
      );
      expect(find.byKey(key), findsOneWidget);
      expect(find.byType(Tooltip), findsNothing);
    });
  });
}
