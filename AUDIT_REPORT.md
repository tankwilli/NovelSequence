# NOVA Sequence — Full App Audit Report

Date: 2026-04-03

Summary
- Performed code inventory, static analysis, dependency review, test runs, and added CI/dev tooling.
- Added CI workflow, pre-commit hook, Dependabot, dev scripts, and profiling guidance.

What I ran
- `flutter pub get` (via bundled SDK)
- `flutter analyze`
- `flutter test --coverage`
- `flutter pub outdated`
- Repository grep scans for secrets/patterns

Tooling added
- CI workflow: `.github/workflows/ci.yml` (format-check, analyze, tests, build, gitleaks scan)
- Dependabot: `.github/dependabot.yml` (weekly pub updates)
- Pre-commit hook: `.githooks/pre-commit` (enforces `dart format` + `flutter analyze`)
- Dev checks script: `scripts/dev_checks.sh`
- Developer guide: `README_DEV.md`
- Perf guide: `tools/perf_profile.md`

High-level findings

- Static analysis surfaced multiple compile-time errors that prevent a clean build and test run:
  - `lib/app.dart`: use of `withValues` on `Color` / `MaterialColor` which does not exist in Flutter SDK (lines ~164, 189, 311). Likely a missing color extension or accidental API name. Replace with `withOpacity` or add a small extension with the intended semantics.
  - `lib/app.dart`: syntax issues around the `MainScreen`/`Scaffold` and the conditional `if (tutorial.isActive)` placement — analyzer shows mismatched parentheses/expected tokens (line ~310). This prevents parsing of the file.
  - `lib/screens/dashboard_screen.dart`: multiple `withValues` calls (lines ~452, 521, 850).
  - `lib/domain/training/tutorial_system.dart`: `Icons.dragon` not found (invalid icon reference).
  - `lib/domain/models/domain_models.dart` vs tests: `NovaConfig` and other domain types' constructors/signatures do not match the expectations in `test/*` — many named parameters expected by tests are missing or renamed (e.g., `stopOnBankrollPercent`, `unitSize`). Either tests or models must be reconciled.
  - `lib/data/simulators/monte_carlo_engine.dart`: type mismatches (assigning double to int), unresolved identifier usage (`NovaEngine` referenced in simulator in a way that analysis flags), and API mismatches for `SimulationRunResult`/`SimulationResults` constructors compared to tests.
  - A number of tests fail to compile because production APIs have changed or were refactored without updating tests.

Test results (summary)
- Several tests failed to compile or assert; a representative sample of failing tests:
  - `test/domain_models_test.dart` — compile errors: missing getters/named params.
  - `test/monte_carlo_test.dart` — compile errors and missing constructor args.
  - `test/pure_functions_test.dart` — missing functions / incorrect signatures (`calculateProgressionBetAmount`, `calculateHandEV`, `analyzeStreak`, etc.).
  - `test/trackers_test.dart` — some behavioral test failures (numeric expectation mismatches) indicating possible logic drift.

Dependency review
- Ran `flutter pub outdated`. Key notes:
  - Direct deps: `flutter_riverpod` is at `2.6.1` (latest `3.3.1`), `cupertino_icons` `1.0.8` -> `1.0.9`.
  - Dev deps: `build_runner` `2.4.13` -> `2.13.1`, `flutter_lints` `4.0.0` -> `6.0.0`, `riverpod_generator` out-of-date.
  - Several transitive packages have newer versions; 3 packages are discontinued (`build_resolvers`, `build_runner_core`, `js`, `macros` flagged as discontinued in report).

Secrets & security
- Searched for API key patterns and common secret filenames under `nova_sequence/` — no obvious API keys or secret files found in source; most sensitive matches were in build/generated artifacts (already present under `build/` and `.dart_tool/`).
- CI now includes a gitleaks job to detect secrets in future PRs. Recommend adding a pre-commit secret scan or a local gitleaks step during CI for stricter checks.

Platform-specific review
- Android: `android/app/build.gradle` contains TODOs for release signing (see file); ensure release signing keys are not committed and configure CI release signing securely.
- iOS: `ios/Runner/Info.plist` looks standard.
- Desktop/embedded build artifacts exist in workspace (e.g., `build/web`) — keep these out of source control.

Vulnerabilities
- I did not run an external vulnerability database scan (e.g., Snyk/OSV) from this environment. I added Dependabot and a gitleaks scan to CI. Recommend integrating a package-vulnerability scanner (Snyk, OSV queries, or GitHub Dependabot alerts) as a next step.

Immediate recommendations (prioritized)
1. Fix the compile blockers so `flutter analyze` and `flutter test` succeed:
   - Replace or reintroduce the `withValues` color helper. If the intent is to set alpha, use `withOpacity()` or implement a small extension in `lib/core/extensions/color_extensions.dart`:

     ```dart
     extension ColorExt on Color {
       Color withValues({double? alpha}) => this.withOpacity(alpha ?? 1.0);
     }
     ```

   - Correct the widget tree syntax in `lib/app.dart` (balance parentheses and ensure conditional widgets are placed inside full widget lists).
   - Fix or align domain model constructors (`NovaConfig`, `SimulationRunResult`, `SimulationResults`, `MonteCarloEngine`) with tests or update tests to match the intended public API.
   - Replace `Icons.dragon` with an available icon or import a custom icon font.

2. Update tests after API stabilization. Tests should be run after each small API change.

3. Upgrade dependencies selectively (use `flutter pub upgrade --major-versions` after fixing breaking changes). Use Dependabot PRs to review major version upgrades.

4. Add runtime error reporting and telemetry (optional): add Sentry or Crashlytics and add application telemetry/metrics per the `appinsights-instrumentation` guidance if you plan to host on Azure.

5. Add integration/UI tests for critical flows and wire them into CI (these help detect regressions early).

Next steps I can take for you (choose any):
- Apply a small, safe patch to restore a `Color` extension and fix the `Icons.dragon` usage so analysis proceeds.
- Triage and update `NovaConfig` and related domain model signatures to match tests (or update tests to match current code).
- Upgrade dependencies incrementally and run tests after each upgrade.
- Add a Snyk/OSV check to CI and run a vulnerability report.
- Create an actionable issue list (GitHub issues) with one failing item per issue and PR templates to guide fixes.

Contact
- I can start applying fixes now — tell me which of the next steps above you want me to do first.
