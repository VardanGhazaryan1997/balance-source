import Foundation

/// One quantity sample, already converted to its metric's canonical unit.
public struct QuantityMeasurement: Identifiable, Hashable, Codable, Sendable {
    /// The health store's identifier. It is stable, which makes repeated imports idempotent.
    public let id: UUID
    public let metric: HealthMetric
    public let value: Double
    public let interval: DateInterval
    /// Time zone in which the sample was recorded, when the store supplies it.
    public let timeZoneIdentifier: String?
    public let source: MeasurementSource
    public let provenance: DataProvenance

    public init(
        id: UUID,
        metric: HealthMetric,
        value: Double,
        interval: DateInterval,
        timeZoneIdentifier: String? = nil,
        source: MeasurementSource,
        provenance: DataProvenance
    ) {
        self.id = id
        self.metric = metric
        self.value = value
        self.interval = interval
        self.timeZoneIdentifier = timeZoneIdentifier
        self.source = source
        self.provenance = provenance
    }
}

/// Sleep stages as reported by the health store. Balance never infers stages itself.
public enum SleepStage: String, Codable, CaseIterable, Sendable {
    case inBed
    case awake
    case asleepUnspecified
    case core
    case deep
    case rem

    public var isAsleep: Bool {
        switch self {
        case .inBed, .awake: false
        case .asleepUnspecified, .core, .deep, .rem: true
        }
    }
}

/// A contiguous period in a single sleep stage.
public struct SleepSegment: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let stage: SleepStage
    public let interval: DateInterval
    public let timeZoneIdentifier: String?
    public let source: MeasurementSource
    public let provenance: DataProvenance

    public init(
        id: UUID,
        stage: SleepStage,
        interval: DateInterval,
        timeZoneIdentifier: String? = nil,
        source: MeasurementSource,
        provenance: DataProvenance
    ) {
        self.id = id
        self.stage = stage
        self.interval = interval
        self.timeZoneIdentifier = timeZoneIdentifier
        self.source = source
        self.provenance = provenance
    }
}

/// Raw input for one analysis run.
public struct HealthHistory: Equatable, Sendable {
    public var quantities: [QuantityMeasurement]
    public var sleep: [SleepSegment]

    public init(quantities: [QuantityMeasurement] = [], sleep: [SleepSegment] = []) {
        self.quantities = quantities
        self.sleep = sleep
    }

    public var containsSimulatedData: Bool {
        quantities.contains { $0.provenance == .simulated }
            || sleep.contains { $0.provenance == .simulated }
    }
}
