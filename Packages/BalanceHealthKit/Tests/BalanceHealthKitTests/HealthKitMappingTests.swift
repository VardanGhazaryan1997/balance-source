// HealthKit exists only on Apple platforms, so this suite is empty on Linux and Windows.
#if canImport(HealthKit)
    import BalanceDomain
    import Foundation
    import HealthKit
    import Testing

    @testable import BalanceHealthKit

    @Suite struct HealthKitMappingTests {
        private let start = Date(timeIntervalSince1970: 1_780_308_000)

        @Test(arguments: HealthMetric.allCases)
        func unitMatchesQuantityType(metric: HealthMetric) {
            #expect(metric.quantityType.is(compatibleWith: metric.unit.healthKitUnit))
        }

        @Test func convertsToCanonicalUnitAndKeepsTimeZone() {
            let sample = HKQuantitySample(
                type: HKQuantityType(.heartRateVariabilitySDNN),
                quantity: HKQuantity(unit: .second(), doubleValue: 0.05),
                start: start, end: start.addingTimeInterval(60),
                metadata: [HKMetadataKeyTimeZone: "Asia/Yerevan"])
            let measurement = QuantityMeasurement(sample, metric: .heartRateVariabilitySDNN)
            #expect(abs(measurement.value - 50) < 1e-9)
            #expect(measurement.id == sample.uuid)
            #expect(measurement.interval.duration == 60)
            #expect(measurement.timeZoneIdentifier == "Asia/Yerevan")
            #expect(measurement.provenance == .measured)
        }

        @Test func mapsEveryKnownSleepStageAndSkipsUnknownOnes() {
            let known: [HKCategoryValueSleepAnalysis: SleepStage] = [
                .inBed: .inBed, .awake: .awake, .asleepUnspecified: .asleepUnspecified,
                .asleepCore: .core, .asleepDeep: .deep, .asleepREM: .rem,
            ]
            for (value, stage) in known {
                #expect(SleepStage(healthKitValue: value.rawValue) == stage)
            }
            #expect(SleepStage(healthKitValue: 999) == nil)
        }

        @Test func rejectsForeignAnchor() {
            #expect(throws: HealthDataError.invalidAnchor) {
                try HealthSyncAnchor(data: Data([1, 2, 3])).healthKitAnchor()
            }
        }
    }
#endif
