import Foundation

/// Identifies the exact rules that produced a result, so stored results stay interpretable
/// after the rules change.
public struct AlgorithmVersion: Hashable, Codable, Sendable, CustomStringConvertible {
    public let name: String
    public let revision: Int

    public init(name: String, revision: Int) {
        self.name = name
        self.revision = revision
    }

    public var description: String { "\(name)@\(revision)" }
}

/// A person's usual range for one daily metric.
///
/// This is a description of their own recent days, not a clinical reference range.
public struct PersonalBaseline: Hashable, Codable, Sendable {
    public let metric: DailyMetric
    public let median: Double
    /// Central range of recent daily values, for example the 10th to 90th percentile.
    public let usualRange: ClosedRange<Double>
    public let coverage: DataCoverage
    public let firstDay: LocalDay
    public let lastDay: LocalDay
    public let version: AlgorithmVersion

    public init(
        metric: DailyMetric,
        median: Double,
        usualRange: ClosedRange<Double>,
        coverage: DataCoverage,
        firstDay: LocalDay,
        lastDay: LocalDay,
        version: AlgorithmVersion
    ) {
        self.metric = metric
        self.median = median
        self.usualRange = usualRange
        self.coverage = coverage
        self.firstDay = firstDay
        self.lastDay = lastDay
        self.version = version
    }
}

/// How much of a window has data. This is a count, not a probability of being right.
public struct DataCoverage: Hashable, Codable, Sendable {
    public let daysWithData: Int
    public let windowDays: Int

    public init(daysWithData: Int, windowDays: Int) {
        self.daysWithData = daysWithData
        self.windowDays = windowDays
    }
}

public struct CalibrationProgress: Hashable, Codable, Sendable {
    public let daysCollected: Int
    public let daysRequired: Int

    public init(daysCollected: Int, daysRequired: Int) {
        self.daysCollected = daysCollected
        self.daysRequired = daysRequired
    }

    public var daysRemaining: Int { max(0, daysRequired - daysCollected) }
}

public enum BaselineStatus: Hashable, Codable, Sendable {
    case calibrating(CalibrationProgress)
    case ready(PersonalBaseline)
}
