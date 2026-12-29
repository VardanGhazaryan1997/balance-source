# Balance

A native Apple Watch and iPhone wellness app that compares your measurements with your own usual range.
Balance is a wellness product. It does not diagnose or treat any condition.

**Status: 0.2.0, not yet compiled for Apple platforms.** The apps read Apple Health, or simulated data when started with
`-MockScenario`. Simulated data is always labelled. Recovery is
experimental. Stress and energy are deliberately not scored.
See [SCIENTIFIC_METHODOLOGY.md](Documentation/SCIENTIFIC_METHODOLOGY.md).

## Layout

| Path | Contents | Builds on |
| --- | --- | --- |
| `Packages/BalanceDomain` | Models and the `HealthDataProviding` protocol | Any platform |
| `Packages/BalanceAnalytics` | Normalization, sleep periods, baselines, comparisons | Any platform |
| `Packages/BalanceMockData` | Reproducible simulated data and an in-memory health store | Any platform |
| `Packages/BalanceDesignSystem` | Tones, range band, simulated-data badge | Logic anywhere, views on Apple platforms |
| `Packages/BalanceFeatures` | Screen state, wording, dashboards | Logic anywhere, views on Apple platforms |
| `Packages/BalanceHealthKit` | HealthKit adapter | Apple platforms |
| `Packages/BalancePersistence` | SwiftData store for check-ins and sessions | Apple platforms |
| `Packages/BalanceSynchronization` | iPhone and Apple Watch sync | Messages anywhere, transport on Apple platforms |
| `Extensions/Widgets` | Widgets and complications | macOS with Xcode |
| `Applications` | Thin iPhone and Apple Watch apps, UI tests | macOS with Xcode |

## Working on Windows

1. Run `powershell -File scripts/check-windows.ps1` to see which tools you have.
2. Test the packages with Docker, which needs no Swift installation:
   `docker run --rm -v "${PWD}:/w" -w /w swift:6.4 scripts/test-packages.sh`
3. Push a branch and open a pull request. CI builds both apps on macOS and attaches screenshots of every scenario
   as the `apple-build` artifact.

## Working on a Mac

Requires Xcode 26 or later; CI uses 27.2.

```sh
brew install xcodegen
xcodegen generate
open Balance.xcodeproj
```

To see another situation, add `-MockScenario unusualNight` to the scheme's launch arguments. The cases are in
`MockScenario.swift`. Before signing, replace `BALANCE_BUNDLE_ID` in `project.yml`.

## Documentation

[Architecture](Documentation/ARCHITECTURE.md) ·
[Feasibility and platforms](Documentation/FEASIBILITY.md) ·
[HealthKit limitations](Documentation/HEALTHKIT_LIMITATIONS.md) ·
[Scientific methodology](Documentation/SCIENTIFIC_METHODOLOGY.md) ·
[Design system](Documentation/DESIGN_SYSTEM.md) ·
[Privacy](Documentation/PRIVACY.md) ·
[Testing](Documentation/TESTING.md) ·
[Roadmap](Documentation/ROADMAP.md) ·
[Backlog](Documentation/BACKLOG.md) ·
[Changelog](CHANGELOG.md) ·
[Decisions](Documentation/ADR)
