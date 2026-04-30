import 'package:flutter_test/flutter_test.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/engine/nova_engine_persistence.dart';

void main() {
  group('NovaEngine persistence', () {
    test('round-trips engine state', () {
      var engine = NovaEngine.create(
        startingBankroll: 10000,
        config: NovaConfig.defaultConfig().copyWith(
          preferredBet: 'Player',
          dragon7Enabled: true,
          dragon7MinCount: 6,
        ),
      );

      engine = engine.seeCards([1, 7, 9, 13]);
      engine = engine.processHand(
        outcome: const PlayerOutcome(),
        didBet: true,
        betAmount: 100,
      );
      engine = engine.pauseSession('Break');

      final encoded = encodeNovaEngineState(engine);
      final restored = decodeNovaEngineState(encoded);

      expect(restored, isNotNull);
      expect(restored!.config, engine.config);
      expect(restored.session, engine.session);
      expect(restored.progression, engine.progression);
      expect(restored.bankerTracker, engine.bankerTracker);
      expect(restored.playerTracker, engine.playerTracker);
      expect(restored.dragonCounter, engine.dragonCounter);
      expect(restored.handHistory, engine.handHistory);
    });

    test('returns null for unsupported schema version', () {
      const raw = '{"schemaVersion":999,"engine":{}}';
      expect(decodeNovaEngineState(raw), isNull);
    });
  });
}
