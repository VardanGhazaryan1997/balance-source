# Testing

| Layer | Where | Runs on |
| --- | --- | --- |
| Domain, analytics, mock data, palette, wording, screen state | `Packages/*/Tests` | Linux, macOS |
| Records, sync messages, reminders, widget content, breathing rhythm | `Packages/*/Tests` | Linux, macOS |
| Random and damaged health data, clock changes, heavy stores | `StressTests`, `RecordPropertyTests` | Linux, macOS |
| Bursts of updates, locked device, races, every situation in six time zones and languages | `ProductionTests` | Linux, macOS |
| SwiftData store | `BalancePersistenceTests` | macOS only |
| HealthKit units, stages, metadata and anchors | `BalanceHealthKitTests` | macOS only. Compiles to nothing on Linux |
| Launch, navigation, trends, check-in, deletion, breathing | `Applications/BalanceiOSUITests` | iOS Simulator in CI |
| Visual check of six scenarios on both devices | `scripts/screenshots.sh` | CI artifact, reviewed by a person |
| Permission sheet, background delivery, sync between devices, widgets on a watch face, notifications, battery | Manual | Physical devices only |

Run everything with `scripts/test-packages.sh`, or one package with `scripts/test-packages.sh BalanceAnalytics`.
Lint with `swift format lint --strict --recursive Packages Applications Extensions`.

## Rules
- Tests fix the time, time zone, locale and seed. No test reads the clock.
- A bug fix comes with a test that failed before it.
- Simulated data proves that the software works, never that a method is valid.

## Known gaps
- No automated watchOS UI tests, accessibility audit or large-text check.
- Tests against a real HealthKit store need a device or a prepared simulator.
