# Profiling & Performance Guide

Use these steps to profile NOVA Sequence and identify CPU, GPU, and memory hotspots.

1) Start the app in profile mode

  - Android (device/emulator):
    flutter run --profile -d <device-id>

  - iOS (simulator):
    flutter run --profile --simulator

2) Launch DevTools

  flutter pub global activate devtools
  flutter pub global run devtools

3) Connect the running app to DevTools

  - Open the URL printed by `devtools` in the host browser.
  - Select the connected app from the app selector.

4) Collect timeline & CPU samples

  - In DevTools, open the `Performance` (timeline) tab.
  - Click `Start recording`, perform the scenario you want to profile, then `Stop recording`.
  - Analyze frame rendering times, UI thread, and raster thread utilization.

5) Memory analysis

  - Use the `Memory` tab to take heap snapshots and examine allocations.
  - Watch for large retained objects, repeated allocations per frame, and leaks.

6) Android systrace

  - Use `flutter drive --profile` or `adb` systrace tools for deeper native tracing.

7) Measure startup

  - Use `flutter run --profile --trace-startup` to capture startup events.

Tips
- Prefer `--profile` mode (not `--debug`) for realistic measurements.
- Minimize noise: close other CPU-heavy apps when profiling.
- Repeat measurements several times and compare.
