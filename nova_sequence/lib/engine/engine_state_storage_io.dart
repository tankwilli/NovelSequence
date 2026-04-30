import 'dart:io';
import 'package:path/path.dart' as p;

Directory _novaStorageDirectory() {
  String basePath;
  if (Platform.isWindows) {
    basePath = Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['APPDATA'] ??
        Directory.systemTemp.path;
  } else if (Platform.isMacOS) {
    final home = Platform.environment['HOME'] ?? '/tmp';
    basePath = p.join(home, 'Library', 'Application Support');
  } else {
    // Linux, iOS, Android, Fuchsia
    final xdgData = Platform.environment['XDG_DATA_HOME'];
    final home = Platform.environment['HOME'] ?? '/tmp';
    basePath = xdgData ?? p.join(home, '.local', 'share');
  }
  return Directory(p.join(basePath, 'NovaSequence'));
}

File _engineStateFile() {
  final dir = _novaStorageDirectory();
  if (!dir.existsSync()) {
    dir.createSync(recursive: true);
  }
  return File(p.join(dir.path, 'engine_state_v1.json'));
}

Future<String?> loadEngineStateRaw() async {
  final file = _engineStateFile();
  if (!await file.exists()) {
    return null;
  }
  return file.readAsString();
}

Future<void> saveEngineStateRaw(String value) async {
  final file = _engineStateFile();
  await file.writeAsString(value, flush: true);
}
