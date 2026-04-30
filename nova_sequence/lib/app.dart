// NOVA Sequence App
// Main application widget with routing and state

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nova_sequence/core/logging/app_logger.dart';
import 'package:nova_sequence/core/runtime/runtime_environment.dart';
import 'package:nova_sequence/domain/models/domain_models.dart';
import 'package:nova_sequence/domain/training/tutorial_system.dart';
import 'package:nova_sequence/engine/nova_engine.dart';
import 'package:nova_sequence/engine/engine_state_storage.dart';
import 'package:nova_sequence/engine/nova_engine_persistence.dart';
import 'package:nova_sequence/data/simulators/monte_carlo_engine.dart';
import 'package:nova_sequence/screens/dashboard_screen.dart';
import 'package:nova_sequence/screens/settings_screen.dart';
import 'package:nova_sequence/screens/history_screen.dart';
import 'package:nova_sequence/screens/simulation_screen.dart';


// =============================================================================
// PROVIDERS (State Management)
// =============================================================================

/// Tutorial state provider
final tutorialProvider = StateNotifierProvider<TutorialNotifier, TutorialState>((ref) {
  return TutorialNotifier();
});

class TutorialNotifier extends StateNotifier<TutorialState> {
  TutorialNotifier() : super(const TutorialState());

  void startTutorial() {
    state = state.copyWith(
      isActive: true,
      currentStep: TutorialStep.welcome,
    );
  }

  void nextStep() {
    final currentIndex = TutorialStep.values.indexOf(state.currentStep);
    if (currentIndex < TutorialStep.values.length - 1) {
      state = state.copyWith(
        currentStep: TutorialStep.values[currentIndex + 1],
      );
    } else {
      state = state.copyWith(
        isActive: false,
        hasCompletedTutorial: true,
      );
    }
  }

  void skipTutorial() {
    state = state.copyWith(
      isActive: false,
      hasCompletedTutorial: true,
    );
  }
}

/// Current engine state provider
final novaEngineProvider = StateNotifierProvider<NovaEngineNotifier, NovaEngine>((ref) {
  return NovaEngineNotifier();
});

/// Nova Engine state notifier
class NovaEngineNotifier extends StateNotifier<NovaEngine> {
  NovaEngineNotifier() : super(NovaEngine.create(startingBankroll: 10000));

  Completer<void>? _hydrationCompleter;

  Future<void> hydrate() async {
    if (isTestRuntime) {
      return;
    }

    // Prevent concurrent hydrations by returning the same completer
    if (_hydrationCompleter != null) {
      return _hydrationCompleter!.future;
    }

    _hydrationCompleter = Completer<void>();
    try {
      final raw = await loadEngineStateRaw();
      if (raw == null || raw.isEmpty) {
        AppLogger.info('No saved engine state found, starting fresh');
        _hydrationCompleter!.complete();
        return;
      }

      final restored = decodeNovaEngineState(raw);
      if (restored != null) {
        state = restored;
        AppLogger.info('Engine state restored (${restored.session.handsPlayed} hands)');
      } else {
        AppLogger.warning('Saved state could not be decoded, starting fresh');
      }
      _hydrationCompleter!.complete();
    } catch (error, stackTrace) {
      AppLogger.error('Failed to hydrate engine state, starting fresh', error, stackTrace);
      _hydrationCompleter!.complete();
    }
  }

  void _persist() {
    if (isTestRuntime) {
      return;
    }

    unawaited(() async {
      try {
        await saveEngineStateRaw(encodeNovaEngineState(state));
      } catch (error, stackTrace) {
        AppLogger.error('Failed to persist engine state', error, stackTrace);
      }
    }());
  }

  void startSession({required int bankroll}) {
    if (bankroll <= 0) {
      AppLogger.warning('startSession called with non-positive bankroll: $bankroll — ignoring');
      return;
    }
    state = NovaEngine.create(startingBankroll: bankroll);
    _persist();
  }

  void processHand(HandOutcome outcome, {bool isDragon7Bet = false}) {
    final decision = state.getDecision();
    if (decision.shouldBet && decision.betAmount != null) {
      state = state.processHand(
        outcome: outcome,
        didBet: true,
        betAmount: decision.betAmount!,
        isDragon7Bet: isDragon7Bet,
      );
      _persist();
    }
  }

  void pauseSession([String reason = 'Manual pause']) {
    state = state.pauseSession(reason);
    _persist();
  }

  void resumeSession() {
    state = state.resumeSession();
    _persist();
  }

  void seeCards(List<int> cards) {
    state = state.seeCards(cards);
    _persist();
  }

  void updateConfig(NovaConfig config) {
    state = state.updateConfig(config);
    _persist();
  }

  void resetConfig() {
    state = state.updateConfig(NovaConfig.defaultConfig());
    _persist();
  }

  void resetSession() {
    state = state.resetSession();
    _persist();
  }

  void resetShoe() {
    state = state.resetShoe();
    _persist();
  }
}

/// Simulation results provider
final simulationResultsProvider = StateProvider<SimulationResults?>((ref) => null);

/// Navigation state
final currentScreenProvider = StateProvider<int>((ref) => 0);

// =============================================================================
// APP WIDGET
// =============================================================================

class NovaSequenceApp extends StatelessWidget {
  const NovaSequenceApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Set system UI overlay style
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'NOVA Sequence',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const MainScreen(),
    );
  }

  ThemeData _buildTheme() {
    // Custom color scheme
    const primaryColor = Color(0xFF0F4C5C); // Teal slate
    const accentColor = Color(0xFFF4D35E); // Warm brass
    const surfaceColor = Color(0xFF111827);
    
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      visualDensity: VisualDensity.comfortable,
      colorScheme: ColorScheme.dark(
        primary: primaryColor,
        secondary: accentColor,
        surface: surfaceColor,
        error: Colors.red.shade400,
      ),
      fontFamily: 'Georgia',
      scaffoldBackgroundColor: const Color(0xFF0B1220),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          height: 1.15,
        ),
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.15,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.35,
          letterSpacing: 0.1,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.25,
        ),
      ),
      // Card theme
      cardTheme: CardTheme(
        elevation: 3,
        margin: EdgeInsets.zero,
        color: const Color(0xFF141C2D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      // AppBar theme
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      // Navigation bar theme
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        elevation: 8,
        backgroundColor: const Color(0xFF0E1728),
        indicatorColor: primaryColor.withOpacity(0.3),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accentColor,
            );
          }
          return const TextStyle(fontSize: 12);
        }),
      ),
      // Elevated button theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1D263A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      // Input decoration theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentColor, width: 2),
        ),
      ),
    );
  }
}

// =============================================================================
// MAIN SCREEN WITH BOTTOM NAVIGATION
// =============================================================================

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(novaEngineProvider.notifier).hydrate();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(currentScreenProvider);
    final tutorial = ref.watch(tutorialProvider);
    final engine = ref.watch(novaEngineProvider);
    
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.casino, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(width: 8),
                const Text('NOVA Sequence'),
              ],
            ),
            actions: [
              // Tutorial button
              IconButton(
                icon: const Icon(Icons.help_outline),
                tooltip: 'Training Tutorial',
                onPressed: () {
                  ref.read(tutorialProvider.notifier).startTutorial();
                },
              ),
              IconButton(
                icon: Icon(engine.session.isPaused ? Icons.play_arrow : Icons.pause),
                tooltip: engine.session.isPaused ? 'Resume Session' : 'Pause Session',
                onPressed: () {
                  final notifier = ref.read(novaEngineProvider.notifier);
                  if (engine.session.isPaused) {
                    notifier.resumeSession();
                  } else {
                    notifier.pauseSession();
                  }
                },
              ),
              // Quick reset button
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Reset Session',
                onPressed: () {
                  ref.read(novaEngineProvider.notifier).resetSession();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Session reset'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.05, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey<int>(currentIndex),
          child: IndexedStack(
            index: currentIndex,
            children: const [
              DashboardScreen(),
              HistoryScreen(),
              SimulationScreen(),
              SettingsScreen(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          ref.read(currentScreenProvider.notifier).state = index;
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Simulate',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    ),
      if (tutorial.isActive)
        TutorialOverlay(
          step: tutorial.currentStep,
          onNext: () {
            ref.read(tutorialProvider.notifier).nextStep();
          },
          onSkip: () {
            ref.read(tutorialProvider.notifier).skipTutorial();
          },
        ),
      ],
    );
  }
}
