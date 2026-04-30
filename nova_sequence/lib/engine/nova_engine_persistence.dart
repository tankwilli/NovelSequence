import 'dart:convert';

import 'package:nova_sequence/core/logging/app_logger.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/domain/trackers/bayesian_tracker.dart';
import 'package:nova_sequence/domain/trackers/dragon7_counter.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/engine/progression_manager.dart';

const int novaEngineSchemaVersion = 1;

String encodeNovaEngineState(NovaEngine engine) {
  final payload = {
    'schemaVersion': novaEngineSchemaVersion,
    'savedAt': DateTime.now().toIso8601String(),
    'engine': _engineToJson(engine),
  };
  return jsonEncode(payload);
}

NovaEngine? decodeNovaEngineState(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    final version = (decoded['schemaVersion'] as num?)?.toInt() ?? 0;
    if (version != novaEngineSchemaVersion) {
      return null;
    }

    final engine = decoded['engine'];
    if (engine is! Map<String, dynamic>) {
      return null;
    }

    return _engineFromJson(engine);
  } on FormatException catch (e) {
    AppLogger.warning('Failed to deserialize NovaEngine state: invalid JSON format');
    AppLogger.error('JSON parsing error', e);
    return null;
  } catch (e, stackTrace) {
    AppLogger.error('Unexpected error deserializing NovaEngine state', e, stackTrace);
    return null;
  }
}

Map<String, dynamic> _engineToJson(NovaEngine engine) {
  return {
    'config': _configToJson(engine.config),
    'session': _sessionToJson(engine.session),
    'progression': _progressionToJson(engine.progression),
    'bankerTracker': _bayesianTrackerToJson(engine.bankerTracker),
    'playerTracker': _bayesianTrackerToJson(engine.playerTracker),
    'dragonCounter': _dragonCounterToJson(engine.dragonCounter),
    'handHistory': engine.handHistory.map(_handResultToJson).toList(),
  };
}

NovaEngine _engineFromJson(Map<String, dynamic> json) {
  Map<String, dynamic> requireMap(String key) {
    final val = json[key];
    if (val == null) throw FormatException('Missing required field: $key');
    if (val is! Map) throw FormatException('Field "$key" must be a Map, got ${val.runtimeType}');
    return Map<String, dynamic>.from(val);
  }

  return NovaEngine(
    config: _configFromJson(requireMap('config')),
    session: _sessionFromJson(requireMap('session')),
    progression: _progressionFromJson(requireMap('progression')),
    bankerTracker: _bayesianTrackerFromJson(requireMap('bankerTracker')),
    playerTracker: _bayesianTrackerFromJson(requireMap('playerTracker')),
    dragonCounter: _dragonCounterFromJson(requireMap('dragonCounter')),
    handHistory: (json['handHistory'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((entry) => _handResultFromJson(Map<String, dynamic>.from(entry)))
        .toList(),
  );
}

Map<String, dynamic> _configToJson(NovaConfig config) {
  return {
    'progression': config.progression,
    'baseUnitPercentage': config.baseUnitPercentage,
    'maxBetPercentage': config.maxBetPercentage,
    'stopLossPercentage': config.stopLossPercentage,
    'takeProfitPercentage': config.takeProfitPercentage,
    'maxConsecutiveLosses': config.maxConsecutiveLosses,
    'maxSessionHands': config.maxSessionHands,
    'maxSessionMinutes': config.maxSessionMinutes,
    'tableMinimum': config.tableMinimum,
    'tableMaximum': config.tableMaximum,
    'preferredBet': config.preferredBet,
    'dragon7Enabled': config.dragon7Enabled,
    'dragon7MinCount': config.dragon7MinCount,
    'minSignalStrength': config.minSignalStrength,
  };
}

NovaConfig _configFromJson(Map<String, dynamic> json) {
  return NovaConfig(
    progression: (json['progression'] as List<dynamic>? ?? const [1, 3, 2, 6])
        .map((value) => (value as num).toInt())
        .toList(),
    baseUnitPercentage: (json['baseUnitPercentage'] as num?)?.toDouble() ?? 0.01,
    maxBetPercentage: (json['maxBetPercentage'] as num?)?.toDouble() ?? 0.10,
    stopLossPercentage: (json['stopLossPercentage'] as num?)?.toDouble() ?? 0.20,
    takeProfitPercentage: (json['takeProfitPercentage'] as num?)?.toDouble() ?? 0.20,
    maxConsecutiveLosses: (json['maxConsecutiveLosses'] as num?)?.toInt() ?? 4,
    maxSessionHands: (json['maxSessionHands'] as num?)?.toInt() ?? 60,
    maxSessionMinutes: (json['maxSessionMinutes'] as num?)?.toInt() ?? 120,
    tableMinimum: (json['tableMinimum'] as num?)?.toInt() ?? 25,
    tableMaximum: (json['tableMaximum'] as num?)?.toInt() ?? 2000,
    preferredBet: json['preferredBet'] as String? ?? 'Banker',
    dragon7Enabled: json['dragon7Enabled'] as bool? ?? false,
    dragon7MinCount: (json['dragon7MinCount'] as num?)?.toInt() ?? 4,
    minSignalStrength: (json['minSignalStrength'] as num?)?.toDouble() ?? 0.03,
  );
}

Map<String, dynamic> _sessionToJson(SessionState session) {
  return {
    'sessionId': session.sessionId,
    'startingBankroll': session.startingBankroll,
    'currentBankroll': session.currentBankroll,
    'handsPlayed': session.handsPlayed,
    'sequenceStep': session.sequenceStep,
    'consecutiveWins': session.consecutiveWins,
    'consecutiveLosses': session.consecutiveLosses,
    'totalBets': session.totalBets,
    'totalWins': session.totalWins,
    'totalLosses': session.totalLosses,
    'sequenceCompletions': session.sequenceCompletions,
    'profit': session.profit,
    'startTime': session.startTime.toIso8601String(),
    'lastBetTime': session.lastBetTime?.toIso8601String(),
    'isActive': session.isActive,
    'isPaused': session.isPaused,
    'pauseReason': session.pauseReason,
  };
}

SessionState _sessionFromJson(Map<String, dynamic> json) {
  return SessionState(
    sessionId: json['sessionId'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
    startingBankroll: (json['startingBankroll'] as num?)?.toInt() ?? 10000,
    currentBankroll: (json['currentBankroll'] as num?)?.toInt() ?? 10000,
    handsPlayed: (json['handsPlayed'] as num?)?.toInt() ?? 0,
    sequenceStep: (json['sequenceStep'] as num?)?.toInt() ?? 0,
    consecutiveWins: (json['consecutiveWins'] as num?)?.toInt() ?? 0,
    consecutiveLosses: (json['consecutiveLosses'] as num?)?.toInt() ?? 0,
    totalBets: (json['totalBets'] as num?)?.toInt() ?? 0,
    totalWins: (json['totalWins'] as num?)?.toInt() ?? 0,
    totalLosses: (json['totalLosses'] as num?)?.toInt() ?? 0,
    sequenceCompletions: (json['sequenceCompletions'] as num?)?.toInt() ?? 0,
    profit: (json['profit'] as num?)?.toInt() ?? 0,
    startTime: DateTime.tryParse(json['startTime'] as String? ?? '') ?? DateTime.now(),
    lastBetTime: DateTime.tryParse(json['lastBetTime'] as String? ?? ''),
    isActive: json['isActive'] as bool? ?? true,
    isPaused: json['isPaused'] as bool? ?? false,
    pauseReason: json['pauseReason'] as String?,
  );
}

Map<String, dynamic> _progressionToJson(ProgressionManager progression) {
  return {
    'sequenceStep': progression.sequenceStep,
    'progression': progression.progression,
    'completions': progression.completions,
    'consecutiveWins': progression.consecutiveWins,
    'consecutiveLosses': progression.consecutiveLosses,
  };
}

ProgressionManager _progressionFromJson(Map<String, dynamic> json) {
  return ProgressionManager(
    sequenceStep: (json['sequenceStep'] as num?)?.toInt() ?? 0,
    progression: (json['progression'] as List<dynamic>? ?? const [1, 3, 2, 6])
        .map((value) => (value as num).toInt())
        .toList(),
    completions: (json['completions'] as num?)?.toInt() ?? 0,
    consecutiveWins: (json['consecutiveWins'] as num?)?.toInt() ?? 0,
    consecutiveLosses: (json['consecutiveLosses'] as num?)?.toInt() ?? 0,
  );
}

Map<String, dynamic> _bayesianTrackerToJson(BayesianTracker tracker) {
  return {
    'wins': tracker.wins,
    'losses': tracker.losses,
    'priorAlpha': tracker.priorAlpha,
    'priorBeta': tracker.priorBeta,
  };
}

BayesianTracker _bayesianTrackerFromJson(Map<String, dynamic> json) {
  return BayesianTracker(
    wins: (json['wins'] as num?)?.toInt() ?? 0,
    losses: (json['losses'] as num?)?.toInt() ?? 0,
    priorAlpha: (json['priorAlpha'] as num?)?.toInt() ?? 1,
    priorBeta: (json['priorBeta'] as num?)?.toInt() ?? 1,
  );
}

Map<String, dynamic> _dragonCounterToJson(Dragon7CardCounter counter) {
  return {
    'runningCount': counter.runningCount,
    'cardsSeen': counter.cardsSeen,
    'numberOfDecks': counter.numberOfDecks,
    'initialCount': counter.initialCount,
  };
}

Dragon7CardCounter _dragonCounterFromJson(Map<String, dynamic> json) {
  return Dragon7CardCounter(
    runningCount: (json['runningCount'] as num?)?.toInt() ?? 0,
    cardsSeen: (json['cardsSeen'] as num?)?.toInt() ?? 0,
    numberOfDecks: (json['numberOfDecks'] as num?)?.toInt() ?? 6,
    initialCount: (json['initialCount'] as num?)?.toInt() ?? 0,
  );
}

Map<String, dynamic> _handResultToJson(HandResult hand) {
  return {
    'handNumber': hand.handNumber,
    'outcome': _outcomeToKey(hand.outcome),
    'didBet': hand.didBet,
    'betAmount': hand.betAmount,
    'dragon7BetAmount': hand.dragon7BetAmount,
    'dragon7Hit': hand.dragon7Hit,
    'profit': hand.profit,
    'sequenceStepAfter': hand.sequenceStepAfter,
    'bankrollAfter': hand.bankrollAfter,
  };
}

HandResult _handResultFromJson(Map<String, dynamic> json) {
  return HandResult(
    handNumber: (json['handNumber'] as num?)?.toInt() ?? 0,
    outcome: _outcomeFromKey(json['outcome'] as String? ?? 'banker'),
    didBet: json['didBet'] as bool? ?? false,
    betAmount: (json['betAmount'] as num?)?.toInt() ?? 0,
    dragon7BetAmount: (json['dragon7BetAmount'] as num?)?.toInt(),
    dragon7Hit: json['dragon7Hit'] as bool? ?? false,
    profit: (json['profit'] as num?)?.toInt(),
    sequenceStepAfter: (json['sequenceStepAfter'] as num?)?.toInt() ?? 0,
    bankrollAfter: (json['bankrollAfter'] as num?)?.toInt() ?? 0,
  );
}

String _outcomeToKey(HandOutcome outcome) {
  return switch (outcome) {
    Dragon7Outcome() => 'dragon7',
    BankerOutcome() => 'banker',
    PlayerOutcome() => 'player',
    TieOutcome() => 'tie',
  };
}

HandOutcome _outcomeFromKey(String key) {
  return switch (key) {
    'dragon7' => const Dragon7Outcome(),
    'player' => const PlayerOutcome(),
    'tie' => const TieOutcome(),
    _ => const BankerOutcome(),
  };
}
