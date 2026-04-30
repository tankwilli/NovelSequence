// NOVA Sequence - Cross-Disciplinary Baccarat Betting System
// Main entry point

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() {
  runApp(
    const ProviderScope(
      child: NovaSequenceApp(),
    ),
  );
}
