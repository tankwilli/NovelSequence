import 'dart:html' as html;
import 'package:nova_sequence/core/logging/app_logger.dart';

const _snapshotStorageKey = 'nova_simulation_snapshots_v1';

Future<String?> loadSimulationSnapshotsRaw() async {
  try {
    final stored = html.window.localStorage[_snapshotStorageKey];
    return stored;
  } catch (_) {
    AppLogger.warning('localStorage access failed (private browsing?), trying sessionStorage');
    try {
      return html.window.sessionStorage[_snapshotStorageKey];
    } catch (fallbackError, fallbackStackTrace) {
      AppLogger.error('Both localStorage and sessionStorage failed', fallbackError, fallbackStackTrace);
      return null;
    }
  }
}

Future<void> saveSimulationSnapshotsRaw(String value) async {
  try {
    html.window.localStorage[_snapshotStorageKey] = value;
  } catch (_) {
    AppLogger.warning('localStorage save failed (private browsing?), trying sessionStorage');
    try {
      html.window.sessionStorage[_snapshotStorageKey] = value;
    } catch (fallbackError, fallbackStackTrace) {
      AppLogger.error('Both localStorage and sessionStorage save failed', fallbackError, fallbackStackTrace);
    }
  }
}
