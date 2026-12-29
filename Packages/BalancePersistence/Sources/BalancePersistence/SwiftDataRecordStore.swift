#if canImport(SwiftData)
    import BalanceDomain
    import Foundation
    import SwiftData

    /// Stores check-ins and breathing sessions on this device only.
    @ModelActor
    public actor SwiftDataRecordStore: RecordStoring {
        private typealias V1 = RecordSchemaV1

        /// - Parameter inMemory: Keeps nothing on disk. For tests.
        public init(inMemory: Bool = false) throws {
            let schema = Schema(versionedSchema: RecordSchemaV1.self)
            // iCloud stays off: App Review does not allow personal health information there.
            // Widgets have no need for these records, so they stay out of the shared container.
            let configuration =
                inMemory
                ? ModelConfiguration(
                    "Balance", schema: schema, isStoredInMemoryOnly: true, groupContainer: .none,
                    cloudKitDatabase: .none)
                : ModelConfiguration(
                    "Balance", schema: schema, url: try Self.storeURL(), cloudKitDatabase: .none)
            let container = try ModelContainer(
                for: schema, migrationPlan: RecordMigrationPlan.self, configurations: [configuration])
            self.init(modelContainer: container)
        }

        /// A folder of its own, so that one setting keeps the database and its side files out of
        /// iCloud Backup.
        static func storeURL(in parent: URL = .applicationSupportDirectory) throws -> URL {
            var folder = parent.appending(path: "Records", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try folder.setResourceValues(values)
            return folder.appending(path: "Balance.store")
        }

        public func records() throws -> RecordSet {
            RecordSet(
                checkIns: try modelContext.fetch(FetchDescriptor<V1.CheckInRecord>()).compactMap { record in
                    Feeling(rawValue: record.feeling).map {
                        WellnessCheckIn(id: record.id, date: record.date, feeling: $0)
                    }
                },
                sessions: try modelContext.fetch(FetchDescriptor<V1.BreathingRecord>()).map {
                    BreathingSession(id: $0.id, start: $0.start, duration: $0.duration)
                },
                deletedIDs: Set(try modelContext.fetch(FetchDescriptor<V1.DeletionRecord>()).map(\.id)))
        }

        @discardableResult
        public func merge(_ changes: RecordSet) throws -> RecordSet {
            let before = try records()
            let after = before.merging(changes)
            guard after != before else { return before }

            let knownIDs = Set(before.checkIns.map(\.id)).union(before.sessions.map(\.id))
            for checkIn in after.checkIns where !knownIDs.contains(checkIn.id) {
                modelContext.insert(V1.CheckInRecord(checkIn))
            }
            for session in after.sessions where !knownIDs.contains(session.id) {
                modelContext.insert(V1.BreathingRecord(session))
            }
            let newDeletions = after.deletedIDs.subtracting(before.deletedIDs)
            for id in newDeletions { modelContext.insert(V1.DeletionRecord(id: id)) }
            for record in try modelContext.fetch(FetchDescriptor<V1.CheckInRecord>())
            where newDeletions.contains(record.id) {
                modelContext.delete(record)
            }
            for record in try modelContext.fetch(FetchDescriptor<V1.BreathingRecord>())
            where newDeletions.contains(record.id) {
                modelContext.delete(record)
            }
            do {
                try modelContext.save()
            } catch {
                modelContext.rollback()
                throw error
            }
            return after
        }
    }
#endif
