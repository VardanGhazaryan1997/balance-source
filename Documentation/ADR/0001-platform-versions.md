# 1. Support iOS 26 and watchOS 26 as minimum

**Status:** accepted, 28 December 2026. Reversible until release.

**Context.** The current systems are version 27. The app is developed without a Mac, so every extra version costs CI time
and cannot be checked by hand. Older watches should keep working.

**Decision.** Minimum iOS 26 and watchOS 26, one major version behind the current one, built with Xcode 27.2.

**Consequences.** One generation of system design to support, and no availability checks so far. The first will be
for detecting a limited HealthKit history window, which needs version 27. To our knowledge
watchOS 26 covers Series 6 and later, the same watches as watchOS 11, so going lower would gain few people. That device
list is unverified. Lowering the minimum means changing `project.yml` and each `Package.swift`.
