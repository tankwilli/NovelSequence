// Dashboard Screen - Main betting interface

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/core/constants/game_constants.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/engine/progression_manager.dart';
import 'package:nova_sequence/domain/trackers/dragon7_counter.dart';


class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(novaEngineProvider);
    final decision = engine.getDecision();
    final stats = engine.getStats();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OutcomeRoadCard(history: engine.handHistory),
          const SizedBox(height: 12),

          // Bankroll Display
          _BankrollCard(
            currentBankroll: engine.session.currentBankroll,
            startingBankroll: engine.session.startingBankroll,
            profit: engine.session.profit,
            roi: engine.session.startingBankroll > 0
                ? engine.session.profit / engine.session.startingBankroll
                : 0.0,
          ),
          const SizedBox(height: 12),

          _BankrollTrendCard(
            startingBankroll: engine.session.startingBankroll,
            history: engine.handHistory,
          ),
          const SizedBox(height: 16),

          // Betting Decision Card
          _BetDecisionCard(
            decision: decision,
            onBetPlaced: () => _simulateBet(context, ref, engine),
          ),
          const SizedBox(height: 12),

          _GuidanceCard(decision: decision, stats: stats, engine: engine),
          const SizedBox(height: 12),
          _SystemHealthCard(engine: engine),
          const SizedBox(height: 16),

          // Progression Indicator
          _ProgressionCard(
            progression: engine.progression,
            currentStep: engine.session.sequenceStep,
          ),
          const SizedBox(height: 16),

          // Stats Row
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Hands',
                  value: engine.session.handsPlayed.toString(),
                  icon: Icons.pan_tool,
                  tooltip: 'Total hands observed in this session.',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'Wins',
                  value: stats.wins.toString(),
                  icon: Icons.trending_up,
                  color: Colors.green,
                  tooltip: 'Hands where total hand profit was positive.',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatCard(
                  label: 'Losses',
                  value: stats.losses.toString(),
                  icon: Icons.trending_down,
                  color: Colors.red,
                  tooltip: 'Hands where total hand profit was negative.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Additional Stats
          Row(
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'Win Rate',
                  value: '${(stats.winRate * 100).toStringAsFixed(1)}%',
                  tooltip: 'Wins divided by total bets placed.',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatCard(
                  label: 'Sequences',
                  value: stats.sequenceCompletions.toString(),
                  tooltip: 'How many full progression cycles completed.',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniStatCard(
                  label: 'Streak',
                  value: stats.currentStreak.toString(),
                  color: stats.currentStreak > 0 ? Colors.amber : null,
                  tooltip: 'Current consecutive win streak tracked by progression.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _ProbabilityCard(
            stats: stats,
            preferredBet: engine.config.preferredBet,
          ),
          const SizedBox(height: 16),

          // Dragon 7 Counter (if enabled)
          if (engine.config.dragon7Enabled)
            Column(
              children: [
                _Dragon7Card(
                  counter: engine.dragonCounter,
                  minCount: engine.config.dragon7MinCount,
                ),
                const SizedBox(height: 12),
                _CardCounterConsole(
                  onCardSeen: (card) {
                    HapticFeedback.selectionClick();
                    ref.read(novaEngineProvider.notifier).seeCards([card]);
                  },
                  onResetCount: () {
                    HapticFeedback.lightImpact();
                    ref.read(novaEngineProvider.notifier).resetShoe();
                  },
                ),
              ],
            ),

          // Action Buttons
          const SizedBox(height: 16),
          _ActionButtons(
            onResetSession: () {
              HapticFeedback.mediumImpact();
              ref.read(novaEngineProvider.notifier).resetSession();
            },
            onResetShoe: () {
              HapticFeedback.lightImpact();
              ref.read(novaEngineProvider.notifier).resetShoe();
            },
          ),
          const SizedBox(height: 24),
          
          // Manual Hand Simulator
          _HandSimulatorCard(
            onOutcomeSelected: (outcome, isDragon7) {
              HapticFeedback.mediumImpact();
              ref.read(novaEngineProvider.notifier).processHand(
                outcome,
                isDragon7Bet: isDragon7,
              );
            },
          ),
        ],
      ),
    );
  }

  void _simulateBet(BuildContext context, WidgetRef ref, engine) {
    final decision = engine.getDecision();
    if (!decision.shouldBet) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bet gate is closed. Resolve stop condition first.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    
    final random = math.Random();
    final value = random.nextDouble();
    final dragon7Bet = engine.config.dragon7Enabled &&
        engine.dragonCounter.trueCount >= engine.config.dragon7MinCount;

    HandOutcome outcome;
    if (value < GameConstants.bankerProbability) {
      final dragon7Hits = dragon7Bet &&
          random.nextDouble() <
              (GameConstants.dragon7Frequency / GameConstants.bankerProbability);
      outcome = dragon7Hits ? const Dragon7Outcome() : const BankerOutcome();
    } else if (value < GameConstants.bankerProbability + GameConstants.playerProbability) {
      outcome = const PlayerOutcome();
    } else {
      outcome = const TieOutcome();
    }

    ref.read(novaEngineProvider.notifier).processHand(
      outcome,
      isDragon7Bet: dragon7Bet,
    );
  }
}

// =============================================================================
// WIDGETS
// =============================================================================

class _BankrollCard extends StatelessWidget {
  final int currentBankroll;
  final int startingBankroll;
  final int profit;
  final double roi;

  const _BankrollCard({
    required this.currentBankroll,
    required this.startingBankroll,
    required this.profit,
    required this.roi,
  });

  @override
  Widget build(BuildContext context) {
    final isProfit = profit >= 0;
    final percentChange = startingBankroll > 0
        ? ((currentBankroll - startingBankroll) / startingBankroll) * 100
        : 0.0;

    return Card(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isProfit
                ? [Colors.green.shade900, Colors.green.shade700]
                : [Colors.red.shade900, Colors.red.shade700],
          ),
        ),
        child: Column(
          children: [
            Text(
              'Current Bankroll',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '\$$currentBankroll',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isProfit ? Icons.arrow_upward : Icons.arrow_downward,
                    color: isProfit ? Colors.greenAccent : Colors.redAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '\$${profit.abs()} (${percentChange.abs().toStringAsFixed(1)}%)',
                    style: TextStyle(
                      color: isProfit ? Colors.greenAccent : Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BetDecisionCard extends StatelessWidget {
  final BettingDecision decision;
  final VoidCallback onBetPlaced;

  const _BetDecisionCard({
    required this.decision,
    required this.onBetPlaced,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: decision.shouldBet ? Colors.green.shade900 : Colors.red.shade900,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (decision.shouldBet) ...[
              const Icon(Icons.casino, color: Colors.amber, size: 40),
              const SizedBox(height: 8),
              Text(
                'PLACE BET',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '\$${decision.betAmount}',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Colors.green.shade900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (decision.dragon7BetAmount != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department, color: Colors.black, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Dragon 7: \$${decision.dragon7BetAmount}',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onBetPlaced,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.green.shade900,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  icon: const Icon(Icons.touch_app),
                  label: const Text(
                    'BET PLACED',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ] else ...[
              const Icon(Icons.stop_circle_outlined, color: Colors.white, size: 48),
              const SizedBox(height: 12),
              Text(
                _getStopReasonText(decision.reason),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _getStopAdvice(decision.reason),
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getStopReasonText(StopReason? reason) {
    return switch (reason) {
      StopReason.emergencyStop => 'Emergency Stop',
      StopReason.takeProfit => 'Take Profit Target',
      StopReason.sessionHandLimit => 'Session Hand Limit',
      StopReason.sessionTimeLimit => 'Session Time Limit',
      StopReason.consecutiveLosses => 'Max Losses Reached',
      StopReason.penetration => 'Shoe Penetration Limit',
      StopReason.paused => 'Session Paused',
      StopReason.tilt => 'Tilt Detected',
      StopReason.noSignal => 'No Playable Signal',
      _ => 'Not Betting',
    };
  }

  String _getStopAdvice(StopReason? reason) {
    return switch (reason) {
      StopReason.emergencyStop => 'Bankroll too low - take a break',
      StopReason.takeProfit => 'Great session! Bank your winnings',
      StopReason.sessionHandLimit => 'You reached the configured hand cap for this session',
      StopReason.sessionTimeLimit => 'Time limit reached - log the session and reset when ready',
      StopReason.consecutiveLosses => 'Walk away and regroup',
      StopReason.penetration => 'New shoe starting soon',
      StopReason.paused => 'Cool down period active',
      StopReason.tilt => 'Take a break - you may be tilted',
      StopReason.noSignal => 'Trend/model alignment is weak - wait for better structure',
      _ => 'Wait for next opportunity',
    };
  }
}

class _ProbabilityCard extends StatelessWidget {
  final SessionStats stats;
  final String preferredBet;

  const _ProbabilityCard({
    required this.stats,
    required this.preferredBet,
  });

  @override
  Widget build(BuildContext context) {
    final bankerEdge = stats.bankerProbability - stats.playerProbability;
    final hasBias = bankerEdge.abs() >= 0.05;
    final suggestedBias = bankerEdge >= 0 ? 'Banker-heavy shoe' : 'Player-heavy shoe';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(width: 8),
                Text(
                  'Probability Model',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                if (stats.isPaused)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Paused',
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniStatCard(
                    label: 'Banker',
                    value: '${(stats.bankerProbability * 100).toStringAsFixed(1)}%',
                    color: Colors.red.shade300,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStatCard(
                    label: 'Player',
                    value: '${(stats.playerProbability * 100).toStringAsFixed(1)}%',
                    color: Colors.blue.shade300,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStatCard(
                    label: 'Duration',
                    value: _formatDuration(stats.sessionDuration),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hasBias
                  ? '$suggestedBias. Preferred bet is $preferredBet.'
                  : 'The shoe is close to neutral. Keep following the configured stop rules.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours == 0) {
      return '${duration.inMinutes}m';
    }
    return '${hours}h ${minutes}m';
  }
}

class _ProgressionCard extends StatelessWidget {
  final ProgressionManager progression;
  final int currentStep;

  const _ProgressionCard({
    required this.progression,
    required this.currentStep,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progression',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    progression.progression.toString(),
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                progression.progression.length,
                (index) => _ProgressionStep(
                  multiplier: progression.progression[index],
                  isCurrent: index == currentStep,
                  isComplete: index < currentStep,
                  stepNumber: index + 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressionStep extends StatelessWidget {
  final int multiplier;
  final bool isCurrent;
  final bool isComplete;
  final int stepNumber;

  const _ProgressionStep({
    required this.multiplier,
    required this.isCurrent,
    required this.isComplete,
    required this.stepNumber,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    if (isCurrent) {
      backgroundColor = Colors.amber;
    } else if (isComplete) {
      backgroundColor = Colors.green;
    } else {
      backgroundColor = Colors.grey.shade800;
    }

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: isCurrent ? 56 : 48,
          height: isCurrent ? 56 : 48,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.5),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              '$multiplier',
              style: TextStyle(
                color: isCurrent ? Colors.black : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isCurrent ? 20 : 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Step $stepNumber',
          style: TextStyle(
            fontSize: 10,
            color: isCurrent ? Colors.amber : Colors.white54,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final String? tooltip;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Tooltip(
              message: tooltip ?? label,
              child: Icon(icon, color: color ?? Colors.white70, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  final String? tooltip;

  const _MiniStatCard({
    required this.label,
    required this.value,
    this.color,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          children: [
            Tooltip(
              message: tooltip ?? label,
              child: Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color ?? Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white54,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dragon7Card extends StatelessWidget {
  final Dragon7CardCounter counter;
  final int minCount;

  const _Dragon7Card({
    required this.counter,
    required this.minCount,
  });

  @override
  Widget build(BuildContext context) {
    final tc = counter.trueCount;
    final shouldBet = tc >= minCount;

    return Card(
      color: shouldBet ? Colors.amber.shade900 : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: shouldBet ? Colors.amber : Colors.grey.shade800,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.local_fire_department,
                color: shouldBet ? Colors.black : Colors.white54,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dragon 7',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Running: ${counter.runningCount}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    'Threshold: $minCount',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'True Count',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  tc.toStringAsFixed(1),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: shouldBet ? Colors.amber : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(counter.penetration * 100).toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardCounterConsole extends StatelessWidget {
  final ValueChanged<int> onCardSeen;
  final VoidCallback onResetCount;

  const _CardCounterConsole({
    required this.onCardSeen,
    required this.onResetCount,
  });

  static const _cards = <(String, int)>[
    ('A', 1),
    ('2', 2),
    ('3', 3),
    ('4', 4),
    ('5', 5),
    ('6', 6),
    ('7', 7),
    ('8', 8),
    ('9', 9),
    ('10', 10),
    ('J', 11),
    ('Q', 12),
    ('K', 13),
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.style),
                const SizedBox(width: 8),
                Text(
                  'Log Seen Cards',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onResetCount,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset Count'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap cards as they appear to keep the Dragon 7 count live.',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _cards.map((card) {
                return ActionChip(
                  label: Text(card.$1),
                  onPressed: () => onCardSeen(card.$2),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final VoidCallback onResetSession;
  final VoidCallback onResetShoe;

  const _ActionButtons({
    required this.onResetSession,
    required this.onResetShoe,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onResetShoe,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('New Shoe'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onResetSession,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              foregroundColor: Colors.red.shade300,
            ),
            icon: const Icon(Icons.restart_alt),
            label: const Text('New Session'),
          ),
        ),
      ],
    );
  }
}

class _HandSimulatorCard extends StatefulWidget {
  final void Function(HandOutcome outcome, bool isDragon7) onOutcomeSelected;

  const _HandSimulatorCard({required this.onOutcomeSelected});

  @override
  State<_HandSimulatorCard> createState() => _HandSimulatorCardState();
}

class _HandSimulatorCardState extends State<_HandSimulatorCard> {
  bool _showDragon7 = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.touch_app, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(width: 8),
                Text(
                  'Simulate Hand',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Select the outcome to simulate a hand:',
              style: TextStyle(fontSize: 12, color: Colors.white54),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SimButton(
                    label: 'Banker',
                    color: Colors.red.shade400,
                    onPressed: () => widget.onOutcomeSelected(
                      _showDragon7 ? const Dragon7Outcome() : const BankerOutcome(),
                      _showDragon7,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SimButton(
                    label: 'Player',
                    color: Colors.blue.shade400,
                    onPressed: () => widget.onOutcomeSelected(const PlayerOutcome(), _showDragon7),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SimButton(
                    label: 'Tie',
                    color: Colors.green.shade400,
                    onPressed: () => widget.onOutcomeSelected(const TieOutcome(), false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Dragon 7 Side Bet Active', style: TextStyle(fontSize: 14)),
              subtitle: Text(
                _showDragon7
                    ? 'If Banker is selected, the hand is treated as a Dragon 7 hit'
                    : 'No side bet',
                style: const TextStyle(fontSize: 12),
              ),
              value: _showDragon7,
              onChanged: (value) => setState(() => _showDragon7 = value),
              dense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}

class _SimButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _SimButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.2),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _BankrollTrendCard extends StatelessWidget {
  final int startingBankroll;
  final List<HandResult> history;

  const _BankrollTrendCard({
    required this.startingBankroll,
    required this.history,
  });

  @override
  Widget build(BuildContext context) {
    final points = <double>[
      startingBankroll.toDouble(),
      ...history.map((h) => h.bankrollAfter.toDouble()),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bankroll Trend', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Trajectory across this session. Flat periods can indicate no-signal pauses.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 90,
              width: double.infinity,
              child: CustomPaint(
                painter: _SparklinePainter(points),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> points;

  const _SparklinePainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      return;
    }

    final minV = points.reduce(math.min);
    final maxV = points.reduce(math.max);
    final range = (maxV - minV).abs() < 0.0001 ? 1.0 : (maxV - minV);

    final line = Paint()
      ..color = Colors.amber
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final baseline = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      baseline,
    );

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = points.length == 1 ? 0.0 : (i / (points.length - 1)) * size.width;
      final yNorm = (points[i] - minV) / range;
      final y = size.height - (yNorm * (size.height - 6)) - 3;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _OutcomeRoadCard extends StatelessWidget {
  final List<HandResult> history;

  const _OutcomeRoadCard({required this.history});

  @override
  Widget build(BuildContext context) {
    final recent = history.length > 30
        ? history.sublist(history.length - 30)
        : history;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.grid_view_rounded, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(width: 8),
                Text(
                  'Shoe Road (Last 30)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Read trend continuity before pressing BET PLACED. Blue = Player, Red = Banker, Green = Tie, Gold = Dragon 7.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              const Text('No outcomes yet. Play a few hands to reveal table texture.')
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: recent.map((hand) {
                  final (color, label) = _outcomeVisual(hand.outcome);
                  return Tooltip(
                    message: 'Hand ${hand.handNumber}: $label',
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  (Color, String) _outcomeVisual(HandOutcome outcome) {
    if (outcome is Dragon7Outcome) return (Colors.amber, 'Dragon 7');
    if (outcome is BankerOutcome) return (Colors.red.shade400, 'Banker');
    if (outcome is PlayerOutcome) return (Colors.blue.shade400, 'Player');
    return (Colors.green.shade400, 'Tie');
  }
}

class _GuidanceCard extends StatelessWidget {
  final BettingDecision decision;
  final SessionStats stats;
  final NovaEngine? engine;

  const _GuidanceCard({
    required this.decision,
    required this.stats,
    this.engine,
  });

  @override
  Widget build(BuildContext context) {
    final gap = (stats.bankerProbability - stats.playerProbability).abs();
    final confidence = (gap * 100).clamp(0, 100).toDouble();
    final confidenceText = confidence < 2
        ? 'Low edge'
        : confidence < 5
            ? 'Medium edge'
            : 'Strong edge';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.psychology_alt),
                const SizedBox(width: 8),
                Text('Decision Guidance', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text(confidenceText, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: confidence / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(999),
            ),
            const SizedBox(height: 10),
            Text(
              decision.shouldBet
                  ? 'Signal is open. Confirm shoe context, then execute the configured progression step.'
                  : 'Signal is blocked by ${decision.reason}. Respect the stop condition before resuming.',
              style: const TextStyle(color: Colors.white70),
            ),
            if (engine != null) ...[
              const SizedBox(height: 8),
              Text(
                'Gate threshold: ${engine!.config.minSignalStrength.toStringAsFixed(2)} | Preferred side: ${engine!.config.preferredBet}',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SystemHealthCard extends StatelessWidget {
  final NovaEngine engine;

  const _SystemHealthCard({required this.engine});

  @override
  Widget build(BuildContext context) {
    final checks = <(String, bool)>[
      ('Bankroll above table minimum', engine.session.currentBankroll >= engine.config.tableMinimum),
      ('Below stop-loss threshold', !engine.session.hasReachedStopLoss(engine.config)),
      ('Below hand limit', !engine.session.hasReachedHandLimit(engine.config)),
      ('Below time limit', !engine.session.hasReachedTimeLimit(engine.config)),
      ('Below penetration cap', engine.currentPenetration < GameConstants.penetrationThreshold),
      ('Not paused', !engine.session.isPaused),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('System Health', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...checks.map((item) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(
                      item.$2 ? Icons.check_circle : Icons.cancel,
                      color: item.$2 ? Colors.green : Colors.red,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item.$1, style: const TextStyle(fontSize: 13))),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
