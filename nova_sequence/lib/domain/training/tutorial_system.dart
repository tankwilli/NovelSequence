// Training Tutorial System for NOVA Sequence
// Interactive guided walkthroughs for learning the system

import 'package:flutter/material.dart';

enum TutorialStep {
  welcome,
  dashboard,
  bettingDecision,
  progression,
  dragon7,
  history,
  simulation,
  settings,
  complete,
}

class TutorialState {
  final bool isActive;
  final TutorialStep currentStep;
  final bool hasCompletedTutorial;

  const TutorialState({
    this.isActive = false,
    this.currentStep = TutorialStep.welcome,
    this.hasCompletedTutorial = false,
  });

  TutorialState copyWith({
    bool? isActive,
    TutorialStep? currentStep,
    bool? hasCompletedTutorial,
  }) {
    return TutorialState(
      isActive: isActive ?? this.isActive,
      currentStep: currentStep ?? this.currentStep,
      hasCompletedTutorial: hasCompletedTutorial ?? this.hasCompletedTutorial,
    );
  }
}

class TutorialContent {
  final TutorialStep step;
  final String title;
  final String description;
  final IconData icon;
  final List<String> highlights;

  const TutorialContent({
    required this.step,
    required this.title,
    required this.description,
    required this.icon,
    required this.highlights,
  });

  static const List<TutorialContent> allSteps = [
    TutorialContent(
      step: TutorialStep.welcome,
      title: 'Welcome to NOVA Sequence',
      description: 'A scientifically-optimized baccarat betting system. This training will teach you how to use the app effectively.',
      icon: Icons.casino,
      highlights: [
        'Cross-disciplinary approach (probability, game theory, neuroscience)',
        '1-3-2-6 progression with Dragon 7 side bet',
        'Bayesian probability tracking',
        'Monte Carlo simulation for testing',
      ],
    ),
    TutorialContent(
      step: TutorialStep.dashboard,
      title: 'Dashboard Overview',
      description: 'The main screen shows your current betting decision and bankroll status.',
      icon: Icons.dashboard,
      highlights: [
        'Bankroll card shows current/profit/ROI',
        'Bet Decision shows whether to bet and how much',
        'Progression indicator shows your 1-3-2-6 position',
        'Stats show hands played, wins, losses',
      ],
    ),
    TutorialContent(
      step: TutorialStep.bettingDecision,
      title: 'Betting Decisions',
      description: 'The system analyzes the shoe using Bayesian probability to determine when to bet.',
      icon: Icons.calculate,
      highlights: [
        'Uses Beta-Binomial probability model',
        'Tracks banker vs player bias in the shoe',
        'Only bets when positive expected value',
        'Stops when bankroll targets reached',
      ],
    ),
    TutorialContent(
      step: TutorialStep.progression,
      title: '1-3-2-6 Progression',
      description: 'The core betting system uses a 4-step progression to maximize wins while limiting losses.',
      icon: Icons.trending_up,
      highlights: [
        'Step 1: Bet 1 unit',
        'Step 2: Bet 3 units (after win)',
        'Step 3: Bet 2 units (after win)',
        'Step 4: Bet 6 units (after win) - then restart',
        'Any loss resets to step 1',
      ],
    ),
    TutorialContent(
      step: TutorialStep.dragon7,
      title: 'Dragon 7 Side Bet',
      description: 'Optional side bet on the Dragon 7 (Banker wins with 3-card total of 7).',
      icon: Icons.local_fire_department,
      highlights: [
        'Pays 40:1 when Banker wins with 3-card total of 7',
        'Card counting (Jacobson system) identifies favorable shoes',
        'Only bet when true count >= threshold',
        'Can significantly boost profits in lucky shoes',
      ],
    ),
    TutorialContent(
      step: TutorialStep.history,
      title: 'Session History',
      description: 'Track your sessions and see detailed statistics over time.',
      icon: Icons.history,
      highlights: [
        'View all hands played',
        'See win/loss ratios',
        'Track Dragon 7 hits',
        'Analyze session profitability',
      ],
    ),
    TutorialContent(
      step: TutorialStep.simulation,
      title: 'Monte Carlo Simulation',
      description: 'Test the system against millions of simulated shoes to verify effectiveness.',
      icon: Icons.science,
      highlights: [
        'Simulate 10,000+ shoes instantly',
        'See expected win rates',
        'Test different configurations',
        'Build confidence in the system',
      ],
    ),
    TutorialContent(
      step: TutorialStep.settings,
      title: 'Configuration',
      description: 'Customize the system to match your preferences and bankroll.',
      icon: Icons.settings,
      highlights: [
        'Set table minimum/maximum',
        'Configure unit size',
        'Enable/disable Dragon 7',
        'Set stop-loss and take-profit targets',
      ],
    ),
  ];

  static TutorialContent getContent(TutorialStep step) {
    return allSteps.firstWhere((c) => c.step == step);
  }
}

class TutorialOverlay extends StatelessWidget {
  final TutorialStep step;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const TutorialOverlay({
    super.key,
    required this.step,
    required this.onNext,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final content = TutorialContent.getContent(step);
    final totalSteps = TutorialStep.values.length - 1; // Exclude 'complete'
    final currentIndex = TutorialStep.values.indexOf(step);
    final progress = currentIndex / totalSteps;
    final isLastStep = step == TutorialContent.allSteps.last.step;

    return Container(
      color: Colors.black87,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Progress indicator
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Step ${currentIndex + 1} of $totalSteps',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor: Colors.white24,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).colorScheme.secondary,
                        ),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                content.icon,
                size: 64,
                color: Theme.of(context).colorScheme.secondary,
              ),
              const SizedBox(height: 24),
              Text(
                content.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                content.description,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: content.highlights.map((h) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.amber, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            h,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: onSkip,
                    child: const Text('Skip', style: TextStyle(color: Colors.white54)),
                  ),
                  ElevatedButton.icon(
                    onPressed: onNext,
                    icon: Icon(isLastStep ? Icons.done : Icons.arrow_forward),
                    label: Text(isLastStep ? 'Get Started' : 'Next'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.secondary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InteractiveTooltip extends StatelessWidget {
  final String message;
  final Widget child;
  final bool enabled;

  const InteractiveTooltip({
    super.key,
    required this.message,
    required this.child,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return Tooltip(
      message: message,
      preferBelow: true,
      child: child,
    );
  }
}
