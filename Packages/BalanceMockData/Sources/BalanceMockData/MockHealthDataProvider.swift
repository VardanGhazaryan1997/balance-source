import BalanceDomain
import Foundation

/// In-memory stand-in for the health store. It mirrors the store's observable behaviour:
/// refused access looks like missing data, and changes are paged from an anchor.
public actor MockHealthDataProvider: HealthDataProviding {
    private enum Change {
        case quantity(QuantityMeasurement)
        case sleep(SleepSegment)
        case deletion(UUID, HealthDataKind)

        var kind: HealthDataKind {
            switch self {
            case .quantity(let measurement): .quantity(measurement.metric)
            case .sleep: .sleep
            case .deletion(_, let kind): kind
            }
        }
    }

    private var log: [Change]
    private var deleted: Set<UUID> = []
    private var requestedKinds: Set<HealthDataKind> = []

    public init(history: HealthHistory) {
        log = history.quantities.map(Change.quantity) + history.sleep.map(Change.sleep)
    }

    public init(
        scenario: MockScenario, now: Date = Date(), timeZone: TimeZone = .current, seed: UInt64 = 7
    ) {
        self.init(
            history: SimulatedHistory(scenario: scenario, now: now, timeZone: timeZone, seed: seed)
                .generate())
    }

    public func readAccessStatus(for kinds: Set<HealthDataKind>) -> ReadAccessStatus {
        kinds.isSubset(of: requestedKinds) ? .requested : .notYetRequested
    }

    public func requestReadAccess(for kinds: Set<HealthDataKind>) {
        requestedKinds.formUnion(kinds)
    }

    public func quantities(_ metric: HealthMetric, in interval: DateInterval) -> [QuantityMeasurement] {
        log.compactMap { change in
            guard case .quantity(let item) = change, item.metric == metric,
                !deleted.contains(item.id), item.interval.intersects(interval)
            else { return nil }
            return item
        }
        .sorted { $0.interval.start < $1.interval.start }
    }

    public func sleepSegments(in interval: DateInterval) -> [SleepSegment] {
        log.compactMap { change in
            guard case .sleep(let item) = change, !deleted.contains(item.id),
                item.interval.intersects(interval)
            else { return nil }
            return item
        }
        .sorted { $0.interval.start < $1.interval.start }
    }

    public func changes(
        for kind: HealthDataKind, since anchor: HealthSyncAnchor?, limit: Int
    ) throws -> HealthChangeBatch {
        let start = try anchor.map(Self.position(of:)) ?? 0
        guard start <= log.count else { throw HealthDataError.invalidAnchor }

        var quantities: [QuantityMeasurement] = []
        var sleep: [SleepSegment] = []
        var deletedIDs: Set<UUID> = []
        var position = start
        while position < log.count, quantities.count + sleep.count + deletedIDs.count < limit {
            let change = log[position]
            position += 1
            guard change.kind == kind else { continue }
            switch change {
            case .quantity(let item) where !deleted.contains(item.id): quantities.append(item)
            case .sleep(let item) where !deleted.contains(item.id): sleep.append(item)
            case .deletion(let id, _): deletedIDs.insert(id)
            case .quantity, .sleep: break
            }
        }
        return HealthChangeBatch(
            quantities: quantities, sleep: sleep, deletedIDs: deletedIDs,
            anchor: HealthSyncAnchor(data: Data(String(position).utf8)))
    }

    /// Simulates a new sample arriving.
    public func add(_ measurement: QuantityMeasurement) {
        log.append(.quantity(measurement))
    }

    /// Simulates a sample being deleted, for example when a watch revises an estimate.
    public func delete(_ measurement: QuantityMeasurement) {
        deleted.insert(measurement.id)
        log.append(.deletion(measurement.id, .quantity(measurement.metric)))
    }

    private static func position(of anchor: HealthSyncAnchor) throws -> Int {
        guard let position = Int(String(decoding: anchor.data, as: UTF8.self)), position >= 0 else {
            throw HealthDataError.invalidAnchor
        }
        return position
    }
}
