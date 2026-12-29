import Foundation

/// A metric summarized to one value per day, which is the grain baselines work at.
public enum DailyMetric: String, Codable, CaseIterable, Sendable {
    /// Median SDNN of samples recorded during the main sleep period.
    case overnightHRV
    case restingHeartRate
    /// Median respiratory rate of samples recorded during the main sleep period.
    case overnightRespiratoryRate
    /// Time asleep in the main sleep period.
    case sleepDuration

    public var unit: MeasurementUnit {
        switch self {
        case .overnightHRV: .milliseconds
        case .restingHeartRate: .beatsPerMinute
        case .overnightRespiratoryRate: .breathsPerMinute
        case .sleepDuration: .seconds
        }
    }
}

public struct DailyValue: Hashable, Codable, Sendable {
    public let metric: DailyMetric
    public let day: LocalDay
    public let value: Double
    /// End dates of the measurements behind this value, oldest first. Never empty.
    public let measurementDates: [Date]
    public let provenance: DataProvenance

    public init(
        metric: DailyMetric,
        day: LocalDay,
        value: Double,
        measurementDates: [Date],
        provenance: DataProvenance
    ) {
        precondition(!measurementDates.isEmpty, "A daily value needs at least one measurement")
        self.metric = metric
        self.day = day
        self.value = value
        self.measurementDates = measurementDates.sorted()
        self.provenance = provenance
    }

    public var lastMeasured: Date { measurementDates[measurementDates.count - 1] }
}

/// The main sleep period attributed to the day on which it ended.
public struct SleepNight: Hashable, Codable, Sendable {
    public let day: LocalDay
    /// From first falling asleep to last waking.
    public let interval: DateInterval
    public let timeAsleep: TimeInterval
    /// Time per stage. Holds only the stages that the source reported.
    public let stageDurations: [SleepStage: TimeInterval]
    public let source: MeasurementSource
    public let provenance: DataProvenance

    public init(
        day: LocalDay,
        interval: DateInterval,
        timeAsleep: TimeInterval,
        stageDurations: [SleepStage: TimeInterval],
        source: MeasurementSource,
        provenance: DataProvenance
    ) {
        self.day = day
        self.interval = interval
        self.timeAsleep = timeAsleep
        self.stageDurations = stageDurations
        self.source = source
        self.provenance = provenance
    }
}
