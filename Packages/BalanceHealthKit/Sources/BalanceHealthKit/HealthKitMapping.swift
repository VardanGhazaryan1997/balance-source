#if canImport(HealthKit)
    import BalanceDomain
    import Foundation
    import HealthKit

    extension HealthMetric {
        var quantityType: HKQuantityType {
            switch self {
            case .heartRate: HKQuantityType(.heartRate)
            case .heartRateVariabilitySDNN: HKQuantityType(.heartRateVariabilitySDNN)
            case .restingHeartRate: HKQuantityType(.restingHeartRate)
            case .walkingHeartRateAverage: HKQuantityType(.walkingHeartRateAverage)
            case .respiratoryRate: HKQuantityType(.respiratoryRate)
            case .stepCount: HKQuantityType(.stepCount)
            case .exerciseTime: HKQuantityType(.appleExerciseTime)
            }
        }
    }

    extension MeasurementUnit {
        var healthKitUnit: HKUnit {
            switch self {
            case .beatsPerMinute, .breathsPerMinute: .count().unitDivided(by: .minute())
            case .milliseconds: .secondUnit(with: .milli)
            case .count: .count()
            case .minutes: .minute()
            case .seconds: .second()
            }
        }
    }

    extension HealthDataKind {
        var sampleType: HKSampleType {
            switch self {
            case .quantity(let metric): metric.quantityType
            case .sleep: HKCategoryType(.sleepAnalysis)
            }
        }
    }

    extension SleepStage {
        /// `nil` for values added by future systems, which are skipped rather than guessed.
        init?(healthKitValue: Int) {
            switch HKCategoryValueSleepAnalysis(rawValue: healthKitValue) {
            case .inBed: self = .inBed
            case .awake: self = .awake
            case .asleepUnspecified: self = .asleepUnspecified
            case .asleepCore: self = .core
            case .asleepDeep: self = .deep
            case .asleepREM: self = .rem
            default: return nil
            }
        }
    }

    extension MeasurementSource {
        init(_ revision: HKSourceRevision) {
            self.init(
                name: revision.source.name,
                bundleIdentifier: revision.source.bundleIdentifier,
                productType: revision.productType)
        }
    }

    extension QuantityMeasurement {
        init(_ sample: HKQuantitySample, metric: HealthMetric) {
            self.init(
                id: sample.uuid,
                metric: metric,
                value: sample.quantity.doubleValue(for: metric.unit.healthKitUnit),
                interval: DateInterval(start: sample.startDate, end: sample.endDate),
                timeZoneIdentifier: sample.metadata?[HKMetadataKeyTimeZone] as? String,
                source: MeasurementSource(sample.sourceRevision),
                provenance: .measured)
        }
    }

    extension SleepSegment {
        init?(_ sample: HKCategorySample) {
            guard let stage = SleepStage(healthKitValue: sample.value) else { return nil }
            self.init(
                id: sample.uuid,
                stage: stage,
                interval: DateInterval(start: sample.startDate, end: sample.endDate),
                timeZoneIdentifier: sample.metadata?[HKMetadataKeyTimeZone] as? String,
                source: MeasurementSource(sample.sourceRevision),
                provenance: .measured)
        }
    }

    extension HealthSyncAnchor {
        init(_ anchor: HKQueryAnchor) throws {
            self.init(data: try NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true))
        }

        func healthKitAnchor() throws -> HKQueryAnchor {
            guard
                let anchor = try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
            else { throw HealthDataError.invalidAnchor }
            return anchor
        }
    }
#endif
