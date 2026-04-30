import 'package:flutter/widgets.dart';

bool get isTestRuntime {
  try {
    final binding = WidgetsBinding.instance;
    return binding.runtimeType.toString().contains('Test');
  } catch (_) {
    return true;
  }
}
