#if canImport(SwiftData)
    import BalanceDomain
    import Foundation
    import SwiftData

    /// Version 1 of the stored data. Never edit it after release: add a version and a migration stage.
    enum RecordSchemaV1: VersionedSchema {
        static let versionIdentifier = Schema.Version(1, 0, 0)
        static var models: [any PersistentModel.Type] {
            [CheckInRecord.self, BreathingRecord.self, DeletionRecord.self]
        }

        @Model
        final class CheckInRecord {
            @Attribute(.unique) var id: UUID
            var date: Date
            var feeling: Int

            init(_ checkIn: WellnessCheckIn) {
                id = checkIn.id
                date = checkIn.date
                feeling = checkIn.feeling.rawValue
            }
        }

        @Model
        final class BreathingRecord {
            @Attribute(.unique) var id: UUID
            var start: Date
            var duration: Double

            init(_ session: BreathingSession) {
                id = session.id
                start = session.start
                duration = session.duration
            }
        }

        /// Remembers a deletion, so that a late copy from the other device cannot undo it.
        @Model
        final class DeletionRecord {
            @Attribute(.unique) var id: UUID

            init(id: UUID) {
                self.id = id
            }
        }
    }

    enum RecordMigrationPlan: SchemaMigrationPlan {
        static var schemas: [any VersionedSchema.Type] { [RecordSchemaV1.self] }
        static var stages: [MigrationStage] { [] }
    }
#endif
