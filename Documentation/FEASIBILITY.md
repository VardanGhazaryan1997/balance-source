# Feasibility and platform choices

Checked on 28 December 2026. "Checked" means read at the source that day. "Unverified" means from general knowledge,
to be confirmed before anything depends on it.

## Development environments

| Task | Windows laptop | Linux container | macOS CI | Cloud Mac | Physical devices |
| --- | --- | --- | --- | --- | --- |
| Edit code, Git | Yes | Yes | – | Yes | – |
| Test domain, analytics, wording | Through Docker or Swift for Windows | Yes (done, Swift 6.4.4) | Yes | Yes | – |
| Compile SwiftUI, HealthKit, Swift Charts | No | No | Yes | Yes | – |
| Simulator and UI tests | No | No | Yes | Yes | – |
| Signing, TestFlight | No | No | Possible with secrets | Yes | – |
| Real sensor data, background delivery, battery | No | No | No | No | Only here |

Swift for Windows is unverified for this repository. The tools installed on the laptop itself have not been
inspected; `scripts/check-windows.ps1` lists them.

## Supported versions

**Minimum: iOS 26 and watchOS 26. Built with Xcode 27.2.** See [ADR 0001](ADR/0001-platform-versions.md).

| Fact | Status |
| --- | --- |
| App Store Connect requires Xcode 26 or later with a version 26 SDK | Checked, developer.apple.com/news/upcoming-requirements |
| GitHub offers an `xcode-27` runner with Xcode 27.0 to 27.3 (27.3 is a release candidate) | Checked, actions/runner-images |
| Swift concurrency HealthKit queries need iOS 15.4 and watchOS 8.5 | Checked, Apple documentation |
| HealthKit background delivery needs watchOS 8 | Checked, Apple documentation |
| watchOS 26 runs on Series 6 and later, SE 2 and later, and every Ultra | Unverified |
| iOS 26 runs on iPhone 11 and later | Unverified |
| Swift Charts, Observation, SwiftData schema versions, vertical watch pages, container backgrounds, Always-On detection and circular complications all predate version 26 | Checked, Apple documentation |
| The API that detects a limited history window needs iOS 27 and watchOS 27 | Checked, Apple documentation |
| Every other call compiles against the version 26 minimum | Unverified until CI runs |

## What is feasible

| Feature | Verdict |
| --- | --- |
| Personal range for HRV, resting heart rate, breathing rate and sleep | Feasible. Implemented on simulated data |
| Continuous stress monitoring, Garmin style | **Not feasible as described.** Apple Watch records HRV on its own schedule, and apps get at most four background updates an hour. A result can only be "latest available" |
| Beat-to-beat analysis (RMSSD) | Possible to investigate: HealthKit exposes heartbeat series. Coverage in real use is unknown |
| 0 to 100 stress score | Blocked on validation, not on technology |
| Energy reserve | Same, with weaker published grounding. Last priority |
| No backend | Feasible. Nothing planned needs a server |
