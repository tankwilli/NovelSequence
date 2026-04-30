/// Platform-specific conditional imports for engine state persistence.
/// Automatically selects the appropriate implementation based on platform:
/// - IO implementation: Desktop/mobile (uses local file system)
/// - Web implementation: Browser-based (uses localStorage)
/// - Stub implementation: Fallback (no persistence)
library;

import 'engine_state_storage_stub.dart'
    if (dart.library.io) 'engine_state_storage_io.dart'
    if (dart.library.html) 'engine_state_storage_web.dart' as impl;

/// Load persisted engine state from storage.
/// Returns the serialized engine state string, or null if no state exists.
Future<String?> loadEngineStateRaw() => impl.loadEngineStateRaw();

/// Save engine state to persistent storage.
/// The [value] should be a JSON-encoded engine state string.
Future<void> saveEngineStateRaw(String value) => impl.saveEngineStateRaw(value);
