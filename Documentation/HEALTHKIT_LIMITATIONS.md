# HealthKit limitations

Statements marked ✓ were read in Apple's documentation on 28 December 2026. Others are open questions.

## Permissions
- ✓ An app cannot tell whether reading was refused. Refused data looks absent. Hence `ReadAccessStatus` has no
  `denied` case, and empty states never say that access was denied.
- ✓ A person can grant only a limited window of recent data. Full access and refused
  access look the same, but a limited window can be detected with `getEarliestAuthorizedSampleDate(for:completion:)`.
  That call needs **iOS 27 and watchOS 27**, so on version 26 we cannot explain a short history.
  `earliestPermittedSampleDate()` is something else: a system-wide limit unrelated to the person's choice.
- ✓ Data before the authorized date is unknown, not absent. Apple asks that baselines work from partial data. The date
  differs per type, so queries must be limited per type.
  **Consequence:** calibration can start with fewer days than expected, and the interface must not call that a fault.
- ✓ Usage descriptions are mandatory. Without them the app crashes when it asks for permission.

## Measurements
- ✓ `heartRateVariabilitySDNN` is SDNN in time units, recorded automatically by Apple Watch. It is not RMSSD, and the
  two must not be compared directly.
- Apple's page gives no sampling schedule. The number of readings per night must be measured on a real watch.
- ✓ Resting heart rate is revised through the day: earlier samples from the current or previous day can be deleted and
  replaced. We use the latest sample per day, and sync must process deletions.
- ✓ Sleep samples can overlap, with "in bed" lying over the stages. Apple Watch records awake time only between two
  sleep samples. We count the union of asleep stages from one source.
- ✓ Apple recommends time zone metadata for sleep samples. It can be missing, in which case the current zone is used.

## Background work
- ✓ Background delivery needs the `com.apple.developer.healthkit.background-delivery` entitlement.
- ✓ On watchOS most types arrive at most hourly. HRV, resting heart rate and sleep are not on the immediate list.
- ✓ On watchOS, HealthKit updates share a budget with background refresh: four an hour, if the app has a complication
  on the active face.
- ✓ An app that fails to call the completion handler three times stops receiving background updates.
- ✓ Background queries do not work in the Simulator. They need a physical device.
- ✓ WidgetKit gives each widget its own daily budget, typically 40 to 70 refreshes for one that is viewed often. Reloads
  while the app is in the foreground are free. Widgets must therefore show the age of what they display.
- ✓ WatchConnectivity transfers happen opportunistically unless both apps are active. The iPhone app must handle session
  deactivation to support switching between watches.
- ✓ The store is encrypted while the device is locked, so background reads can fail. That is not "no data".

## Paging changes
Apple's sample code for anchored queries continues only while there are both added **and** deleted samples, which would
stop early whenever a batch holds just one kind. `HealthChangeBatch.isEmpty` is true only when both are empty.

## Rules
- ✓ HealthKit data may not be used for advertising or sold, and a privacy policy is required.
- No personal health information in iCloud (App Review Guideline 5.1.3, unverified wording). SwiftData must be set up
  with CloudKit off.
- A workout session must not be started just to get background time.
