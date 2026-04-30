// Settings Screen - Configuration options

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/app.dart';
import 'package:nova_sequence/core/constants/ui_constants.dart';

import 'package:nova_sequence/engine/progression_manager.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _bankrollController;

  @override
  void initState() {
    super.initState();
    final engine = ref.read(novaEngineProvider);
    _bankrollController = TextEditingController(
      text: engine.session.startingBankroll.toString(),
    );
  }

  @override
  void dispose() {
    _bankrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = ref.watch(novaEngineProvider);
    final config = engine.config;
    final unitSize = engine.session.unitSizeForConfig(config);
    final previewBets = config.progression
        .map((mult) => (unitSize * mult).clamp(config.tableMinimum, config.tableMaximum))
        .toList(growable: false);
    final bankrollSetupCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Starting Bankroll',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _bankrollController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      prefixText: '\$ ',
                      hintText: 'Enter amount',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    final amount = int.tryParse(_bankrollController.text);
                    if (amount == null || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter a valid bankroll amount.')),
                      );
                      return;
                    }
                    if (amount < config.tableMinimum) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Bankroll must be at least table minimum (\$${config.tableMinimum}).',
                          ),
                        ),
                      );
                      return;
                    }

                    ref.read(novaEngineProvider.notifier).startSession(
                      bankroll: amount,
                    );
                    HapticFeedback.mediumImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Session started with \$$amount'),
                        backgroundColor: Colors.green.shade700,
                      ),
                    );
                  },
                  child: const Text('Start'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [5000, 10000, 25000, 50000].map((amount) {
                return ActionChip(
                  label: Text('\$$amount'),
                  onPressed: () {
                    _bankrollController.text = amount.toString();
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
    final livePreviewCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.visibility),
                const SizedBox(width: 8),
                Text('Live Bet Preview', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Current unit: \$$unitSize. This is what each progression step will stake right now.',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(previewBets.length, (index) {
                return Chip(
                  label: Text('Step ${index + 1}: \$${previewBets[index]}'),
                );
              }),
            ),
          ],
        ),
      ),
    );
    final progressionCard = Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Sequence'),
            subtitle: Text(config.progression.toString()),
            trailing: const Icon(Icons.chevron_right),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Variant',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: ProgressionVariants.names.map((name) {
                    return ButtonSegment(
                      value: name,
                      label: Text(name),
                    );
                  }).toList(),
                  selected: {_getProgressionName(config.progression)},
                  onSelectionChanged: (selected) {
                    final newProgression = ProgressionVariants.getVariant(
                      selected.first,
                    );
                    ref.read(novaEngineProvider.notifier).updateConfig(
                      config.copyWith(progression: newProgression),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final bettingCard = Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Unit Size'),
            subtitle: Text('${(config.baseUnitPercentage * 100).toStringAsFixed(1)}% of bankroll'),
            trailing: SizedBox(
              width: 150,
              child: Slider(
                value: config.baseUnitPercentage,
                min: 0.005,
                max: 0.05,
                divisions: 9,
                label: '${(config.baseUnitPercentage * 100).toStringAsFixed(1)}%',
                onChanged: (value) {
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(baseUnitPercentage: value),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Table Minimum'),
            subtitle: Text('\$${config.tableMinimum}'),
            trailing: DropdownButton<int>(
              value: config.tableMinimum,
              items: ({10, 15, 25, 50, 100, config.tableMinimum}.toList()..sort())
                  .map((v) => DropdownMenuItem(value: v, child: Text('\$$v')))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  final safeMax = config.tableMaximum < v ? v : config.tableMaximum;
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(tableMinimum: v, tableMaximum: safeMax),
                  );
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Table Maximum'),
            subtitle: Text('\$${config.tableMaximum}'),
            trailing: DropdownButton<int>(
              value: config.tableMaximum,
              items: ({500, 1000, 2000, 5000, 10000, config.tableMaximum}.toList()..sort())
                  .map((v) => DropdownMenuItem(value: v, child: Text('\$$v')))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  final safeMin = config.tableMinimum > v ? v : config.tableMinimum;
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(tableMaximum: v, tableMinimum: safeMin),
                  );
                }
              },
            ),
          ),
          ListTile(
            title: const Text('Preferred Bet'),
            subtitle: Text(config.preferredBet),
            trailing: Switch(
              value: config.preferredBet == 'Banker',
              onChanged: (value) {
                ref.read(novaEngineProvider.notifier).updateConfig(
                  config.copyWith(
                    preferredBet: value ? 'Banker' : 'Player',
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
    final stopRulesCard = Card(
      child: Column(
        children: [
          ListTile(
            title: const Text('Stop Loss'),
            subtitle: Text('${(config.stopLossPercentage * 100).toStringAsFixed(0)}% of bankroll'),
            trailing: SizedBox(
              width: 150,
              child: Slider(
                value: config.stopLossPercentage,
                min: 0.10,
                max: 0.50,
                divisions: 8,
                label: '${(config.stopLossPercentage * 100).toStringAsFixed(0)}%',
                onChanged: (value) {
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(stopLossPercentage: value),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Take Profit'),
            subtitle: Text('${(config.takeProfitPercentage * 100).toStringAsFixed(0)}% of bankroll'),
            trailing: SizedBox(
              width: 150,
              child: Slider(
                value: config.takeProfitPercentage,
                min: 0.10,
                max: 0.50,
                divisions: 8,
                label: '${(config.takeProfitPercentage * 100).toStringAsFixed(0)}%',
                onChanged: (value) {
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(takeProfitPercentage: value),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Max Consecutive Losses'),
            subtitle: Text('${config.maxConsecutiveLosses} losses'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: config.maxConsecutiveLosses > 2
                      ? () {
                          ref.read(novaEngineProvider.notifier).updateConfig(
                            config.copyWith(
                              maxConsecutiveLosses: config.maxConsecutiveLosses - 1,
                            ),
                          );
                        }
                      : null,
                ),
                Text('${config.maxConsecutiveLosses}'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: config.maxConsecutiveLosses < 10
                      ? () {
                          ref.read(novaEngineProvider.notifier).updateConfig(
                            config.copyWith(
                              maxConsecutiveLosses: config.maxConsecutiveLosses + 1,
                            ),
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Signal Threshold'),
            subtitle: Text(
              'Bet only when score >= ${config.minSignalStrength.toStringAsFixed(2)}',
            ),
            trailing: SizedBox(
              width: 170,
              child: Slider(
                value: config.minSignalStrength,
                min: 0.00,
                max: 0.20,
                divisions: 20,
                label: config.minSignalStrength.toStringAsFixed(2),
                onChanged: (value) {
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(minSignalStrength: value),
                  );
                },
              ),
            ),
          ),
          ListTile(
            title: const Text('Max Session Hands'),
            subtitle: Text('${config.maxSessionHands} hands'),
            trailing: DropdownButton<int>(
              value: config.maxSessionHands,
              items: ({40, 60, 80, 100, 120, config.maxSessionHands}.toList()..sort())
                  .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  ref.read(novaEngineProvider.notifier).updateConfig(
                    config.copyWith(maxSessionHands: v),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
    final dragonCard = Card(
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Enable Dragon 7 Betting'),
            subtitle: const Text('Track card count for side bet opportunity'),
            value: config.dragon7Enabled,
            onChanged: (value) {
              ref.read(novaEngineProvider.notifier).updateConfig(
                config.copyWith(dragon7Enabled: value),
              );
            },
          ),
          if (config.dragon7Enabled) ...[
            const Divider(height: 1),
            ListTile(
              title: const Text('Min True Count'),
              subtitle: Text('Bet when true count >= ${config.dragon7MinCount}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: config.dragon7MinCount > 10
                        ? () {
                            ref.read(novaEngineProvider.notifier).updateConfig(
                              config.copyWith(
                                dragon7MinCount: config.dragon7MinCount - 1,
                              ),
                            );
                          }
                        : null,
                  ),
                  Text('${config.dragon7MinCount}'),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: config.dragon7MinCount < 30
                        ? () {
                            ref.read(novaEngineProvider.notifier).updateConfig(
                              config.copyWith(
                                dragon7MinCount: config.dragon7MinCount + 1,
                              ),
                            );
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    final currentSessionCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _QuickStatRow(
              label: 'Current Bankroll',
              value: '\$${engine.session.currentBankroll}',
            ),
            _QuickStatRow(
              label: 'Hands Played',
              value: '${engine.session.handsPlayed}',
            ),
            _QuickStatRow(
              label: 'Profit/Loss',
              value: '\$${engine.session.profit}',
              valueColor: engine.session.profit >= 0 ? Colors.green : Colors.red,
            ),
          ],
        ),
      ),
    );
    const riskNotesCard = Card(
      child: ExpansionTile(
        title: Text('Risk Notes'),
        subtitle: Text('Tap for explanations of key controls'),
        childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _HintLine('Unit Size controls volatility. Larger units amplify both gains and losses.'),
          _HintLine('Stop Loss is a hard session floor. If triggered, pause and reset mentally.'),
          _HintLine('Take Profit helps lock wins and reduce overplay in favorable sessions.'),
          _HintLine('Max Consecutive Losses is your anti-tilt guardrail for discipline.'),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= UIConstants.breakpointWide;
        final panelWidth = isWide ? ((constraints.maxWidth - 32) / 2).clamp(320.0, 680.0) : constraints.maxWidth;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SettingsPanel(
                    title: 'Bankroll Setup',
                    width: panelWidth,
                    child: bankrollSetupCard,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _SettingsPanel(
                        width: panelWidth,
                        child: livePreviewCard,
                      ),
                      SizedBox(
                        width: panelWidth,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                ref.read(novaEngineProvider.notifier).resetConfig();
                                HapticFeedback.lightImpact();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Configuration reset to defaults')),
                                );
                              },
                              icon: const Icon(Icons.restore),
                              label: const Text('Reset Config To Defaults'),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _SettingsPanel(title: 'Progression', width: panelWidth, child: progressionCard),
                      _SettingsPanel(title: 'Betting', width: panelWidth, child: bettingCard),
                      _SettingsPanel(title: 'Stop Rules', width: panelWidth, child: stopRulesCard),
                      _SettingsPanel(title: 'Dragon 7 Card Counting', width: panelWidth, child: dragonCard),
                      _SettingsPanel(title: 'Current Session', width: panelWidth, child: currentSessionCard),
                      _SettingsPanel(width: panelWidth, child: riskNotesCard),
                    ],
                  ),
                  if (config.tableMinimum == config.tableMaximum) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.orange.withOpacity(0.15),
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: Colors.orange),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Table min and max are equal. Bet sizing flexibility is currently disabled.',
                                style: TextStyle(color: Colors.orange),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Reset Session?'),
                            content: const Text(
                              'This will reset all progress and start fresh with the current bankroll.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  ref.read(novaEngineProvider.notifier).resetSession();
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Session reset'),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                child: const Text('Reset'),
                              ),
                            ],
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        padding: const EdgeInsets.all(16),
                      ),
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Reset Session'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _getProgressionName(List<int> progression) {
    if (listEquals(progression, ProgressionVariants.conservative)) return 'Conservative';
    if (listEquals(progression, ProgressionVariants.standard)) return 'Standard';
    if (listEquals(progression, ProgressionVariants.aggressive)) return 'Aggressive';
    if (listEquals(progression, ProgressionVariants.goldenRatio)) return 'Golden Ratio';
    return 'Standard';
  }
}

class _SettingsPanel extends StatelessWidget {
  final String? title;
  final double width;
  final Widget child;

  const _SettingsPanel({
    this.title,
    required this.width,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) _SectionHeader(title: title!),
          child,
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: Colors.amber,
        ),
      ),
    );
  }
}

class _QuickStatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _QuickStatRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _HintLine extends StatelessWidget {
  final String text;

  const _HintLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.info_outline, size: 14, color: Colors.amber),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
