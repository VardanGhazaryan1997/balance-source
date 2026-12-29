import BalanceDomain
import Foundation

/// Removes duplicates and values that cannot be real, and puts samples in time order.
public struct MeasurementNormalizer: Sendable {
    public struct Result: Equatable, Sendable {
        public let accepted: [QuantityMeasurement]
        public let rejected: [QuantityMeasurement]
    }

    public init() {}

    public func normalize(_ measurements: [QuantityMeasurement]) -> Result {
        var seenIDs = Set<UUID>()
        var seenReadings = Set<ReadingKey>()
        var accepted: [QuantityMeasurement] = []
        var rejected: [QuantityMeasurement] = []

        // Sorting by ID as well as time makes the outcome independent of input order.
        let ordered = measurements.sorted {
            ($0.interval.start, $0.id.uuidString) < ($1.interval.start, $1.id.uuidString)
        }
        for measurement in ordered where seenIDs.insert(measurement.id).inserted {
            guard isPlausible(measurement) else {
                rejected.append(measurement)
                continue
            }
            if seenReadings.insert(ReadingKey(measurement)).inserted {
                accepted.append(measurement)
            }
        }
        return Result(accepted: accepted, rejected: rejected)
    }

    /// Wide limits that catch corrupt data and unit mistakes. They say nothing about
    /// whether a value is healthy.
    private func isPlausible(_ measurement: QuantityMeasurement) -> Bool {
        let value = measurement.value
        guard value.isFinite else { return false }
        switch measurement.metric {
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage: return (20...300).contains(value)
        case .heartRateVariabilitySDNN: return value > 0 && value <= 500
        case .respiratoryRate: return (3...80).contains(value)
        case .stepCount, .exerciseTime: return value >= 0
        }
    }

    /// Two samples with different IDs but the same source, period and value are one
    /// reading that was written twice.
    private struct ReadingKey: Hashable {
        let metric: HealthMetric
        let interval: DateInterval
        let value: Double
        let bundleIdentifier: String

        init(_ measurement: QuantityMeasurement) {
            metric = measurement.metric
            interval = measurement.interval
            value = measurement.value
            bundleIdentifier = measurement.source.bundleIdentifier
        }
    }
}
