// History Screen - Session history and statistics

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/core/constants/ui_constants.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

enum _HistoryFilter { last20, last50, all }
enum _OutcomeFilter { all, wins, losses, pushes }

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.last50;
  _OutcomeFilter _outcomeFilter = _OutcomeFilter.all;

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(novaEngineProvider);
    final stats = engine.getStats();
    final history = engine.handHistory;
    final recentWindow = history.length > 20
        ? history.sublist(history.length - 20)
        : history;
    final recentProfit = recentWindow.fold<int>(
      0,
      (sum, hand) => sum + (hand.profit ?? 0),
    );
    final hitRate = recentWindow.isEmpty
        ? 0.0
        : recentWindow.where((h) => (h.profit ?? 0) > 0).length / recentWindow.length;

    final filteredHistory = switch (_filter) {
      _HistoryFilter.last20 => history.length > 20 ? history.sublist(history.length - 20) : history,
      _HistoryFilter.last50 => history.length > 50 ? history.sublist(history.length - 50) : history,
      _HistoryFilter.all => history,
    };

    final outcomeFilteredHistory = filteredHistory.where((hand) {
      return switch (_outcomeFilter) {
        _OutcomeFilter.all => true,
        _OutcomeFilter.wins => (hand.profit ?? 0) > 0,
        _OutcomeFilter.losses => (hand.profit ?? 0) < 0,
        _OutcomeFilter.pushes => (hand.profit ?? 0) == 0,
      };
    }).toList(growable: false);

    final recentFormCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Form (Last 20)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _KpiChip(
                  label: 'Recent P&L',
                  value: '${recentProfit >= 0 ? '+' : '-'}\$${recentProfit.abs()}',
                ),
                _KpiChip(label: 'Recent Hit Rate', value: '${(hitRate * 100).toStringAsFixed(1)}%'),
                _KpiChip(label: 'Hands Tracked', value: '${history.length}'),
              ],
            ),
          ],
        ),
      ),
    );
    final summaryCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Summary',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  final summary = [
                    'Hands: ${stats.totalHands}',
                    'Bets: ${stats.totalBets}',
                    'Win Rate: ${(stats.winRate * 100).toStringAsFixed(1)}%',
                    'Profit: \$${stats.profit}',
                    'ROI: ${(stats.roi * 100).toStringAsFixed(1)}%',
                  ].join(' | ');
                  Clipboard.setData(ClipboardData(text: summary));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Session summary copied')),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy Summary'),
              ),
            ),
            const Divider(),
            _SummaryRow(label: 'Hands Played', value: '${stats.totalHands}'),
            _SummaryRow(label: 'Total Bets', value: '${stats.totalBets}'),
            _SummaryRow(label: 'Wins', value: '${stats.wins}'),
            _SummaryRow(label: 'Losses', value: '${stats.losses}'),
            _SummaryRow(label: 'Win Rate', value: '${(stats.winRate * 100).toStringAsFixed(1)}%'),
            _SummaryRow(label: 'Sequence Completions', value: '${stats.sequenceCompletions}'),
            _SummaryRow(label: 'Current Streak', value: '${stats.currentStreak}'),
            _SummaryRow(label: 'Max Loss Streak', value: '${stats.maxLossStreak}'),
            _SummaryRow(label: 'Profit', value: '\$${stats.profit}'),
            _SummaryRow(label: 'ROI', value: '${(stats.roi * 100).toStringAsFixed(1)}%'),
            _SummaryRow(label: 'Avg Bet Size', value: '\$${stats.avgBetSize.toStringAsFixed(0)}'),
            _SummaryRow(label: 'Session Duration', value: _formatDuration(stats.sessionDuration)),
            _SummaryRow(label: 'Banker Model', value: '${(stats.bankerProbability * 100).toStringAsFixed(1)}%'),
            _SummaryRow(label: 'Player Model', value: '${(stats.playerProbability * 100).toStringAsFixed(1)}%'),
          ],
        ),
      ),
    );
    final insightCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Model Insight',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              stats.bankerProbability >= stats.playerProbability
                  ? 'Banker is leading the observed shoe model by ${((stats.bankerProbability - stats.playerProbability) * 100).toStringAsFixed(1)} points.'
                  : 'Player is leading the observed shoe model by ${((stats.playerProbability - stats.bankerProbability) * 100).toStringAsFixed(1)} points.',
            ),
            if (stats.isPaused) ...[
              const SizedBox(height: 8),
              const Text(
                'This session is currently paused.',
                style: TextStyle(color: Colors.orange),
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Interpretation: use this model as context, not certainty. If edge collapses and loss streak grows, step away.',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= UIConstants.breakpointWide;
        final fullWidth = constraints.maxWidth;
        final widePanel = isWide ? ((fullWidth - 32) / 2).clamp(320.0, 680.0) : fullWidth;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      SizedBox(width: widePanel, child: recentFormCard),
                      SizedBox(
                        width: widePanel,
                        child: _HistoryTrendCard(
                          startingBankroll: engine.session.startingBankroll,
                          history: filteredHistory,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(width: widePanel, child: summaryCard),
                      SizedBox(width: widePanel, child: insightCard),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Hand History',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<_HistoryFilter>(
                    segments: const [
                      ButtonSegment(value: _HistoryFilter.last20, label: Text('Last 20')),
                      ButtonSegment(value: _HistoryFilter.last50, label: Text('Last 50')),
                      ButtonSegment(value: _HistoryFilter.all, label: Text('All')),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (selected) {
                      setState(() {
                        _filter = selected.first;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<_OutcomeFilter>(
                    segments: const [
                      ButtonSegment(value: _OutcomeFilter.all, label: Text('All Outcomes')),
                      ButtonSegment(value: _OutcomeFilter.wins, label: Text('Wins')),
                      ButtonSegment(value: _OutcomeFilter.losses, label: Text('Losses')),
                      ButtonSegment(value: _OutcomeFilter.pushes, label: Text('Pushes')),
                    ],
                    selected: {_outcomeFilter},
                    onSelectionChanged: (selected) {
                      setState(() {
                        _outcomeFilter = selected.first;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  if (outcomeFilteredHistory.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text('No hands match the current filters'),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: outcomeFilteredHistory.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final hand = outcomeFilteredHistory[outcomeFilteredHistory.length - 1 - index];
                          return ExpansionTile(
                            dense: true,
                            leading: _buildOutcomeIcon(hand),
                            title: Text('Hand ${hand.handNumber}'),
                            subtitle: Text(
                              hand.dragon7BetAmount != null
                                  ? '${hand.outcome.name} - Main: \$${hand.betAmount} | Dragon 7: \$${hand.dragon7BetAmount}'
                                  : '${hand.outcome.name} - Bet: \$${hand.betAmount}',
                            ),
                            trailing: hand.profit != null
                                ? Text(
                                    hand.profit! >= 0
                                        ? '+\$${hand.profit}'
                                        : '-\$${hand.profit!.abs()}',
                                    style: TextStyle(
                                      color: hand.profit! >= 0 ? Colors.green : Colors.red,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : const Text('No bet'),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Outcome: ${hand.outcome.name}'),
                                    Text('Total Stake: \$${hand.totalStake}'),
                                    Text('Sequence Step After: ${hand.sequenceStepAfter + 1}'),
                                    Text('Bankroll After: \$${hand.bankrollAfter}'),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  if (history.length > 50)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Showing last 50 of ${history.length} hands',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOutcomeIcon(HandResult hand) {
    Color color;
    IconData icon;
    
    if (hand.profit == null) {
      color = Colors.grey;
      icon = Icons.remove;
    } else if (hand.profit! > 0) {
      color = Colors.green;
      icon = Icons.trending_up;
    } else if (hand.profit == 0) {
      color = Colors.orange;
      icon = Icons.horizontal_rule;
    } else {
      color = Colors.red;
      icon = Icons.trending_down;
    }
    
    return CircleAvatar(
      radius: 16,
      backgroundColor: color.withAlpha(51),
      child: Icon(icon, color: color, size: 18),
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

class _KpiChip extends StatelessWidget {
  final String label;
  final String value;

  const _KpiChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _HistoryTrendCard extends StatelessWidget {
  final int startingBankroll;
  final List<HandResult> history;

  const _HistoryTrendCard({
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
            Text('Bankroll Path', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Visual session trajectory for the selected history window.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 90,
              width: double.infinity,
              child: CustomPaint(
                painter: _HistorySparklinePainter(points),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistorySparklinePainter extends CustomPainter {
  final List<double> points;

  const _HistorySparklinePainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final minV = points.reduce(math.min);
    final maxV = points.reduce(math.max);
    final range = (maxV - minV).abs() < 0.0001 ? 1.0 : (maxV - minV);

    final line = Paint()
      ..color = Colors.lightBlueAccent
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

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
  bool shouldRepaint(covariant _HistorySparklinePainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
