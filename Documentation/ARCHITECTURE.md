# Architecture

```
Applications (iPhone, Watch)      choose implementations, nothing else
   ├── BalanceFeatures            screen state, wording, SwiftUI screens
   │      ├── BalanceDesignSystem
   │      └── BalanceAnalytics    pure functions over domain models
   ├── BalanceHealthKit ───────┐
   ├── BalanceMockData ────────┤
   ├── BalancePersistence ─────┼──▶ BalanceDomain   models, HealthDataProviding, RecordStoring
   └── BalanceSynchronization ─┘
Widget extensions ──▶ BalanceFeatures      read one shared file, never health data
```

`BalanceDomain` depends on nothing, and everything except the design system may depend on it. Analytics never imports
SwiftUI or HealthKit, so it can be tested on Linux in seconds.

## Pipeline

`TodayModel` reads history through `HealthDataProviding`. `DailyAnalyzer` then runs away from the main thread:

1. `MeasurementNormalizer`: drop duplicates and impossible values, sort.
2. `SleepNightBuilder`: one main sleep period per day, from a single source.
3. `DailyValueExtractor`: one value per metric per day.
4. `BaselineEngine`: usual range from earlier days, or calibration progress.
5. `ComparisonEngine`: one of six states, with source dates, data quality and versions.

`TodayPresenter` turns the result into text. Every step is a pure function of its input, the time and the time zone.

## App state

`AppModel` owns access, records, reminders and the Today and Trends models. `Composition` creates it once at launch, with
HealthKit and SwiftData, or with sample data when the app is started with `-MockScenario`. Effects on the outside, such as
reloading widgets and sending records, are closures passed in, so tests can observe them.

New health data wakes the app through `HealthKitChangeMonitor`. It reloads Today, which writes the widget file.

## Rules in the types
- `AssessmentOutcome` is an enum with data per case, so a calibrating or stale assessment cannot carry a comparison.
- `DataProvenance` is required on every measurement, so simulated data is always labelled.
- `ReadAccessStatus` has no `denied`, because HealthKit does not reveal it.
- Units are converted once, in the HealthKit adapter.

## How this maps to the engines in the brief

| Brief | Now |
| --- | --- |
| HealthDataEngine | `HealthDataProviding` and its two implementations |
| DataQualityEngine | `MeasurementNormalizer`, `DataQuality` |
| BaselineEngine | `BaselineEngine` |
| FeatureExtractionEngine | `SleepNightBuilder`, `DailyValueExtractor` |
| StressEngine | Always unavailable |
| ConfidenceEngine | `DataCoverage`. A separate engine waits for an estimate to be confident about |
| InsightEngine | `TodayPresenter` |
| RecoveryEngine, EnergyEngine | Not created. The assessment kinds exist |

`BalanceSubscriptions` does not exist. The brief says to add subscriptions only once the free app is valuable.
