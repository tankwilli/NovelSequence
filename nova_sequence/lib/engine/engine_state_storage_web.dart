import 'dart:html' as html;
import 'package:nova_sequence/core/logging/app_logger.dart';

const _engineStateStorageKey = 'nova_engine_state_v1';

Future<String?> loadEngineStateRaw() async {
  try {
    final stored = html.window.localStorage[_engineStateStorageKey];
    return stored;
  } catch (_) {
    AppLogger.warning('localStorage access failed (private browsing?), trying sessionStorage');
    try {
      return html.window.sessionStorage[_engineStateStorageKey];
    } catch (fallbackError, fallbackStackTrace) {
      AppLogger.error('Both localStorage and sessionStorage failed', fallbackError, fallbackStackTrace);
      return null;
    }
  }
}

Future<void> saveEngineStateRaw(String value) async {
  try {
    html.window.localStorage[_engineStateStorageKey] = value;
  } catch (_) {
    AppLogger.warning('localStorage save failed (private browsing?), trying sessionStorage');
    try {
      html.window.sessionStorage[_engineStateStorageKey] = value;
    } catch (fallbackError, fallbackStackTrace) {
      AppLogger.error('Both localStorage and sessionStorage save failed', fallbackError, fallbackStackTrace);
    }
  }
}
