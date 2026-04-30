# Development Guide — NOVA Sequence

This document collects developer tooling and workflows to iterate quickly, run tests, and profile performance.

Getting started
- Ensure you have a Flutter SDK installed and `flutter` and `dart` are on PATH. This repository includes helper batch scripts for Windows: `dev.bat`.

Common commands
- Format: `dart format .`
- Analyze: `flutter analyze`
- Run unit tests: `flutter test`
- Run tests and collect coverage: `flutter test --coverage`
- Local dev checks (Linux/macOS): `./scripts/dev_checks.sh`
- Windows helper: `dev.bat analyze`, `dev.bat test`, `dev.bat web`, `dev.bat run:web`

Windows run notes
- Run Flutter commands from `C:\Projects\NovelSequenceApp\nova_sequence` (the folder with `pubspec.yaml`).
- If running from repository root, prefer `dev.bat run:web` which resolves paths and launches the web server on `http://localhost:8080`.

Pre-commit hooks
1. Enable repository hooks (recommended):

   git config core.hooksPath .githooks

2. Make hook executable (UNIX):

   chmod +x .githooks/pre-commit

CI
- A GitHub Actions workflow was added at `.github/workflows/ci.yml` that runs format-check, `flutter analyze`, tests with coverage and a web build on each push/PR to `main`.

Profiling & performance
- See `tools/perf_profile.md` for step-by-step instructions on running with the Flutter profiler and using DevTools.

Code generation
- If you use `build_runner` (for Riverpod generators etc) run:

  flutter pub run build_runner build --delete-conflicting-outputs

Notes
- The CI uploads `coverage/lcov.info` as an artifact. To push coverage to Codecov or similar, add the required secrets to your repo settings and extend the CI workflow.
