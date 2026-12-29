import Foundation

public enum AssessmentKind: Hashable, Codable, Sendable {
    /// Where today's value sits relative to the person's own usual range.
    case comparison(DailyMetric)
    case physiologicalStress
    case recovery
    case energyReserve
}

public enum RangePosition: String, Codable, Sendable {
    case belowUsual
    case withinUsual
    case aboveUsual
}

public struct BaselineComparison: Hashable, Codable, Sendable {
    public let position: RangePosition
    public let baseline: PersonalBaseline

    public init(position: RangePosition, baseline: PersonalBaseline) {
        self.position = position
        self.baseline = baseline
    }
}

public enum UnavailabilityReason: String, Codable, Sendable {
    /// No scientifically validated method exists in the app yet, so no result is given.
    case methodNotValidated
    case healthStoreUnavailable
}

/// The six states an assessment can be in. Data that only makes sense in one state lives
/// in that state's case, so a "calibrating" assessment cannot carry a result by accident.
public enum AssessmentOutcome: Hashable, Codable, Sendable {
    case available(BaselineComparison)
    case calibrating(CalibrationProgress)
    case insufficientData
    case staleData(lastMeasured: Date)
    case unreliableData
    case unavailable(UnavailabilityReason)
}

/// Descriptive notes on the data behind an assessment.
public struct DataQuality: Hashable, Codable, Sendable {
    /// Measurements that contributed to the reading.
    public let measurementCount: Int
    /// Measurements discarded during normalization in the assessed period.
    public let rejectedCount: Int

    public init(measurementCount: Int, rejectedCount: Int) {
        self.measurementCount = measurementCount
        self.rejectedCount = rejectedCount
    }
}

public struct Assessment: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let kind: AssessmentKind
    public let outcome: AssessmentOutcome
    public let assessedAt: Date
    /// The most recent daily value. It may be present while calibrating or stale, in which
    /// case it must be shown with its date and never as a current result.
    public let reading: DailyValue?
    public let contributingMetrics: [DailyMetric]
    public let dataQuality: DataQuality
    public let algorithmVersion: AlgorithmVersion

    public init(
        id: UUID,
        kind: AssessmentKind,
        outcome: AssessmentOutcome,
        assessedAt: Date,
        reading: DailyValue?,
        contributingMetrics: [DailyMetric],
        dataQuality: DataQuality,
        algorithmVersion: AlgorithmVersion
    ) {
        self.id = id
        self.kind = kind
        self.outcome = outcome
        self.assessedAt = assessedAt
        self.reading = reading
        self.contributingMetrics = contributingMetrics
        self.dataQuality = dataQuality
        self.algorithmVersion = algorithmVersion
    }

    public var sourceMeasurementDates: [Date] { reading?.measurementDates ?? [] }

    public var baselineVersion: AlgorithmVersion? {
        guard case .available(let comparison) = outcome else { return nil }
        return comparison.baseline.version
    }
}
