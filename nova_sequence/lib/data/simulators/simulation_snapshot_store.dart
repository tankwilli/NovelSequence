import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/core/logging/app_logger.dart';
import 'package:nova_sequence/core/runtime/runtime_environment.dart';
import 'package:nova_sequence/data/simulators/monte_carlo_engine.dart';
import 'package:nova_sequence/data/simulators/snapshot_storage.dart';

const _snapshotSchemaVersion = 1;

class SimulationSnapshot {
  final DateTime createdAt;
  final int totalRuns;
  final double averageRoi;
  final double winRate;
  final double stopLossRate;

  const SimulationSnapshot({
    required this.createdAt,
    required this.totalRuns,
    required this.averageRoi,
    required this.winRate,
    required this.stopLossRate,
  });

  factory SimulationSnapshot.fromResults(SimulationResults results) {
    return SimulationSnapshot(
      createdAt: DateTime.now(),
      totalRuns: results.totalRuns,
      averageRoi: results.averageROI,
      winRate: results.winRate,
      stopLossRate: results.stopLossRate,
    );
  }

  factory SimulationSnapshot.fromJson(Map<String, dynamic> json) {
    return SimulationSnapshot(
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      totalRuns: (json['totalRuns'] as num?)?.toInt() ?? 0,
      averageRoi: (json['averageRoi'] as num?)?.toDouble() ?? 0,
      winRate: (json['winRate'] as num?)?.toDouble() ?? 0,
      stopLossRate: (json['stopLossRate'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'createdAt': createdAt.toIso8601String(),
      'totalRuns': totalRuns,
      'averageRoi': averageRoi,
      'winRate': winRate,
      'stopLossRate': stopLossRate,
    };
  }
}

final simulationSnapshotsProvider =
    StateNotifierProvider<SimulationSnapshotNotifier, List<SimulationSnapshot>>((ref) {
  return SimulationSnapshotNotifier();
});

class SimulationSnapshotNotifier extends StateNotifier<List<SimulationSnapshot>> {
  SimulationSnapshotNotifier() : super(const []) {
    if (!isTestRuntime) {
      _load();
    }
  }

  Future<void> addSnapshot(SimulationResults results) async {
    final next = [
      SimulationSnapshot.fromResults(results),
      ...state,
    ];
    state = next.take(5).toList(growable: false);
    await _save();
  }

  Future<void> clear() async {
    state = const [];
    await _save();
  }

  Future<void> _load() async {
    try {
      final raw = await loadSimulationSnapshotsRaw();
      if (raw == null || raw.isEmpty) {
        return;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        state = const [];
        return;
      }

      final version = (decoded['schemaVersion'] as num?)?.toInt() ?? 0;
      if (version != _snapshotSchemaVersion) {
        AppLogger.warning('Ignoring simulation snapshot payload with schema version $version');
        state = const [];
        return;
      }

      final parsed = decoded['snapshots'] as List<dynamic>? ?? const [];
      state = parsed
          .whereType<Map>()
          .map((entry) => SimulationSnapshot.fromJson(Map<String, dynamic>.from(entry)))
          .toList(growable: false);
    } catch (error, stackTrace) {
      AppLogger.error('Failed to load simulation snapshots', error, stackTrace);
      state = const [];
    }
  }

  Future<void> _save() async {
    if (isTestRuntime) {
      return;
    }

    try {
      final encoded = jsonEncode({
        'schemaVersion': _snapshotSchemaVersion,
        'savedAt': DateTime.now().toIso8601String(),
        'snapshots': state.map((s) => s.toJson()).toList(growable: false),
      });
      await saveSimulationSnapshotsRaw(encoded);
    } catch (error, stackTrace) {
      AppLogger.error('Failed to save simulation snapshots', error, stackTrace);
    }
  }
}
