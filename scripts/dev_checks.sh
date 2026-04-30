#!/usr/bin/env bash
set -euo pipefail

echo "Running developer checks: pub get, format, analyze, tests"
PROJECT_DIR="$(dirname "$0")/.."
cd "$PROJECT_DIR"

flutter pub get

echo "-> Checking formatting"
dart format --set-exit-if-changed .

echo "-> Running static analysis"
flutter analyze

echo "-> Running tests (with coverage)"
flutter test --coverage

echo "All checks completed successfully."
