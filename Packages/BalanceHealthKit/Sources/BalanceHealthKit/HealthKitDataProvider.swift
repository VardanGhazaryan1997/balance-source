#if canImport(HealthKit)
    import BalanceDomain
    import Foundation
    import HealthKit

    /// Reads health data from HealthKit. It never writes.
    ///
    /// It has not been exercised on a physical device yet.
    public struct HealthKitDataProvider: HealthDataProviding {
        private let store: HKHealthStore

        public init(store: HKHealthStore = HKHealthStore()) {
            self.store = store
        }

        public func readAccessStatus(for kinds: Set<HealthDataKind>) async throws -> ReadAccessStatus {
            guard HKHealthStore.isHealthDataAvailable() else { return .unsupported }
            switch try await store.statusForAuthorizationRequest(toShare: [], read: objectTypes(kinds)) {
            case .shouldRequest: return .notYetRequested
            case .unnecessary: return .requested
            default: return .unknown
            }
        }

        public func requestReadAccess(for kinds: Set<HealthDataKind>) async throws {
            try requireStore()
            try await store.requestAuthorization(toShare: [], read: objectTypes(kinds))
        }

        public func quantities(
            _ metric: HealthMetric, in interval: DateInterval
        ) async throws -> [QuantityMeasurement] {
            try requireStore()
            let query = HKSampleQueryDescriptor(
                predicates: [
                    .quantitySample(type: metric.quantityType, predicate: Self.overlapping(interval))
                ],
                sortDescriptors: [SortDescriptor(\.startDate)])
            return try await query.result(for: store).map { QuantityMeasurement($0, metric: metric) }
        }

        public func sleepSegments(in interval: DateInterval) async throws -> [SleepSegment] {
            try requireStore()
            let query = HKSampleQueryDescriptor(
                predicates: [
                    .categorySample(
                        type: HKCategoryType(.sleepAnalysis), predicate: Self.overlapping(interval))
                ],
                sortDescriptors: [SortDescriptor(\.startDate)])
            return try await query.result(for: store).compactMap(SleepSegment.init)
        }

        public func changes(
            for kind: HealthDataKind, since anchor: HealthSyncAnchor?, limit: Int
        ) async throws -> HealthChangeBatch {
            try requireStore()
            let start = try anchor?.healthKitAnchor()
            switch kind {
            case .quantity(let metric):
                let result = try await HKAnchoredObjectQueryDescriptor(
                    predicates: [.quantitySample(type: metric.quantityType)], anchor: start, limit: limit
                ).result(for: store)
                return HealthChangeBatch(
                    quantities: result.addedSamples.map { QuantityMeasurement($0, metric: metric) },
                    sleep: [],
                    deletedIDs: Set(result.deletedObjects.map(\.uuid)),
                    anchor: try HealthSyncAnchor(result.newAnchor))
            case .sleep:
                let result = try await HKAnchoredObjectQueryDescriptor(
                    predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis))],
                    anchor: start, limit: limit
                ).result(for: store)
                return HealthChangeBatch(
                    quantities: [],
                    sleep: result.addedSamples.compactMap(SleepSegment.init),
                    deletedIDs: Set(result.deletedObjects.map(\.uuid)),
                    anchor: try HealthSyncAnchor(result.newAnchor))
            }
        }

        private func requireStore() throws {
            guard HKHealthStore.isHealthDataAvailable() else {
                throw HealthDataError.healthStoreUnavailable
            }
        }

        private func objectTypes(_ kinds: Set<HealthDataKind>) -> Set<HKObjectType> {
            Set(kinds.map { $0.sampleType as HKObjectType })
        }

        /// With no options, HealthKit matches every sample that overlaps the interval.
        private static func overlapping(_ interval: DateInterval) -> NSPredicate {
            HKQuery.predicateForSamples(withStart: interval.start, end: interval.end)
        }
    }
#endif
