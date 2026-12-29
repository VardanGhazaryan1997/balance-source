import Foundation

/// A kind of data that can be read and synchronized independently.
public enum HealthDataKind: Hashable, Codable, Sendable {
    case quantity(HealthMetric)
    case sleep
}

/// What the platform will say about read access.
///
/// There is deliberately no `denied` case. The health store does not reveal whether
/// reading was refused; refused data simply looks absent.
public enum ReadAccessStatus: Equatable, Sendable {
    /// The device has no health store.
    case unsupported
    /// At least one requested kind has never been presented to the person.
    case notYetRequested
    /// The person has already answered. Their answer is not known.
    case requested
    case unknown
}

/// Opaque position in the health store's change history.
public struct HealthSyncAnchor: Hashable, Codable, Sendable {
    public let data: Data

    public init(data: Data) {
        self.data = data
    }
}

/// Changes to one kind of data since an anchor.
public struct HealthChangeBatch: Equatable, Sendable {
    public let quantities: [QuantityMeasurement]
    public let sleep: [SleepSegment]
    public let deletedIDs: Set<UUID>
    public let anchor: HealthSyncAnchor

    public init(
        quantities: [QuantityMeasurement],
        sleep: [SleepSegment],
        deletedIDs: Set<UUID>,
        anchor: HealthSyncAnchor
    ) {
        self.quantities = quantities
        self.sleep = sleep
        self.deletedIDs = deletedIDs
        self.anchor = anchor
    }

    /// An empty batch means the caller has caught up. A batch that holds only
    /// deletions is not empty, so paging must continue past it.
    public var isEmpty: Bool {
        quantities.isEmpty && sleep.isEmpty && deletedIDs.isEmpty
    }
}

/// Read-only access to health data, independent of HealthKit.
public protocol HealthDataProviding: Sendable {
    func readAccessStatus(for kinds: Set<HealthDataKind>) async throws -> ReadAccessStatus
    func requestReadAccess(for kinds: Set<HealthDataKind>) async throws

    /// Samples that overlap `interval`, ordered by start date.
    func quantities(_ metric: HealthMetric, in interval: DateInterval) async throws -> [QuantityMeasurement]
    func sleepSegments(in interval: DateInterval) async throws -> [SleepSegment]

    /// Up to `limit` changes since `anchor`. Pass `nil` to start from the beginning.
    func changes(
        for kind: HealthDataKind,
        since anchor: HealthSyncAnchor?,
        limit: Int
    ) async throws -> HealthChangeBatch
}

public enum HealthDataError: Error, Equatable, Sendable {
    case healthStoreUnavailable
    case invalidAnchor
}
