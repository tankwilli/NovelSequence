import 'package:flutter/foundation.dart';

class AppLogger {
  const AppLogger._();

  static void info(String message) {
    debugPrint('[NOVA][INFO] $message');
  }

  static void warning(String message) {
    debugPrint('[NOVA][WARN] $message');
  }

  static void warn(String message, [Object? error, StackTrace? stackTrace]) {
    debugPrint('[NOVA][WARN] $message');
    if (error != null) {
      debugPrint('[NOVA][WARN] $error');
    }
    if (stackTrace != null) {
      debugPrint('$stackTrace');
    }
  }

  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    debugPrint('[NOVA][ERROR] $message');
    if (error != null) {
      debugPrint('[NOVA][ERROR] $error');
    }
    if (stackTrace != null) {
      debugPrint('$stackTrace');
    }
  }
}
