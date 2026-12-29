import Foundation

/// How a person says they feel. It is only ever entered by hand, never inferred.
public enum Feeling: Int, Codable, CaseIterable, Sendable {
    case veryLow = 1
    case low
    case neutral
    case good
    case veryGood
}

public struct WellnessCheckIn: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let date: Date
    public let feeling: Feeling

    public init(id: UUID = UUID(), date: Date, feeling: Feeling) {
        self.id = id
        self.date = date
        self.feeling = feeling
    }
}

public struct BreathingSession: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let start: Date
    /// Time actually spent, which is shorter than planned if the person stopped early.
    public let duration: TimeInterval

    public init(id: UUID = UUID(), start: Date, duration: TimeInterval) {
        self.id = id
        self.start = start
        self.duration = duration
    }
}

/// Everything a person creates in Balance, plus the IDs of what they deleted.
///
/// Records never change after creation. Merging is therefore a union minus deletions, and gives
/// the same result in any order and any number of times. Saving and syncing both rely on that.
public struct RecordSet: Equatable, Codable, Sendable {
    public private(set) var checkIns: [WellnessCheckIn]
    public private(set) var sessions: [BreathingSession]
    public private(set) var deletedIDs: Set<UUID>

    public init(
        checkIns: [WellnessCheckIn] = [], sessions: [BreathingSession] = [], deletedIDs: Set<UUID> = []
    ) {
        self.checkIns = Self.unique(checkIns, without: deletedIDs) { $0.date }
        self.sessions = Self.unique(sessions, without: deletedIDs) { $0.start }
        self.deletedIDs = deletedIDs
    }

    public func merging(_ other: RecordSet) -> RecordSet {
        RecordSet(
            checkIns: checkIns + other.checkIns, sessions: sessions + other.sessions,
            deletedIDs: deletedIDs.union(other.deletedIDs))
    }

    /// Marks every record as deleted, so that the deletion also reaches the other device.
    public func deletingAll() -> RecordSet {
        RecordSet(deletedIDs: deletedIDs.union(checkIns.map(\.id)).union(sessions.map(\.id)))
    }

    /// Records from `date` on, with all deletions.
    public func since(_ date: Date) -> RecordSet {
        RecordSet(
            checkIns: checkIns.filter { $0.date >= date }, sessions: sessions.filter { $0.start >= date },
            deletedIDs: deletedIDs)
    }

    /// The same content in parts of at most `size` items, for transports that limit message size.
    /// Parts can be merged in any order.
    public func parts(ofAtMost size: Int) -> [RecordSet] {
        precondition(size > 0)
        func split<Item>(_ items: [Item], _ wrap: ([Item]) -> RecordSet) -> [RecordSet] {
            stride(from: 0, to: items.count, by: size).map { wrap(Array(items[$0..<min($0 + size, items.count)])) }
        }
        return split(checkIns) { RecordSet(checkIns: $0) } + split(sessions) { RecordSet(sessions: $0) }
            + split(Array(deletedIDs)) { RecordSet(deletedIDs: Set($0)) }
    }

    /// Newest first.
    private static func unique<Record: Identifiable>(
        _ records: [Record], without deleted: Set<UUID>, date: (Record) -> Date
    ) -> [Record] where Record.ID == UUID {
        var seen = deleted
        return records.filter { seen.insert($0.id).inserted }
            .sorted { (date($0), $0.id.uuidString) > (date($1), $1.id.uuidString) }
    }
}

public protocol RecordStoring: Sendable {
    func records() async throws -> RecordSet
    /// Adds and deletes in one step. Returns everything now stored.
    @discardableResult
    func merge(_ changes: RecordSet) async throws -> RecordSet
}

/// Keeps records for as long as the app runs. Used for sample data and tests.
public actor InMemoryRecordStore: RecordStoring {
    private var current: RecordSet

    public init(_ records: RecordSet = RecordSet()) {
        current = records
    }

    public func records() -> RecordSet { current }

    public func merge(_ changes: RecordSet) -> RecordSet {
        current = current.merging(changes)
        return current
    }
}
