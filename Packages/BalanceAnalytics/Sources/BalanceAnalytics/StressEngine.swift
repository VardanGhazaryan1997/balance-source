import BalanceDomain
import Foundation

/// Placeholder for physiological stress estimation. It never returns a result.
///
/// Balance has no validated method yet, and inventing one would mislead people. The engine
/// exists so that the interface and storage handle "unavailable" honestly from day one.
/// SCIENTIFIC_METHODOLOGY.md lists what must be true before this changes.
public struct StressEngine: Sendable {
    public static let version = AlgorithmVersion(name: "stress-not-implemented", revision: 0)

    public init() {}

    public func assess(at now: Date, id: UUID = UUID()) -> Assessment {
        Assessment(
            id: id, kind: .physiologicalStress, outcome: .unavailable(.methodNotValidated),
            assessedAt: now, reading: nil, contributingMetrics: [],
            dataQuality: DataQuality(measurementCount: 0, rejectedCount: 0),
            algorithmVersion: Self.version)
    }
}
