import Foundation

/// A quantity that Balance reads from the platform health store.
///
/// Values are always carried in the unit given by ``unit``. Adapters convert at the
/// boundary, so nothing downstream needs to reason about units.
public enum HealthMetric: String, Codable, CaseIterable, Sendable {
    case heartRate
    /// Heart rate variability as SDNN. Apple's health store reports SDNN, which is not
    /// interchangeable with the RMSSD figures that many other wearables publish.
    case heartRateVariabilitySDNN
    case restingHeartRate
    case walkingHeartRateAverage
    case respiratoryRate
    case stepCount
    case exerciseTime

    public var unit: MeasurementUnit {
        switch self {
        case .heartRate, .restingHeartRate, .walkingHeartRateAverage: .beatsPerMinute
        case .heartRateVariabilitySDNN: .milliseconds
        case .respiratoryRate: .breathsPerMinute
        case .stepCount: .count
        case .exerciseTime: .minutes
        }
    }
}

public enum MeasurementUnit: String, Codable, Sendable {
    case beatsPerMinute
    case milliseconds
    case breathsPerMinute
    case count
    case minutes
    case seconds
}
