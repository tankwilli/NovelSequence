import 'snapshot_storage_stub.dart'
    if (dart.library.io) 'snapshot_storage_io.dart'
    if (dart.library.html) 'snapshot_storage_web.dart' as impl;

Future<String?> loadSimulationSnapshotsRaw() => impl.loadSimulationSnapshotsRaw();

Future<void> saveSimulationSnapshotsRaw(String value) =>
    impl.saveSimulationSnapshotsRaw(value);
