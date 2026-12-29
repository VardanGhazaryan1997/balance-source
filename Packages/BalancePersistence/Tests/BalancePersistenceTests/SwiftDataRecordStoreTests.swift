// SwiftData exists only on Apple platforms, so this suite is empty on Linux and Windows.
#if canImport(SwiftData)
    import BalanceDomain
    import Foundation
    import Testing

    @testable import BalancePersistence

    @Suite struct SwiftDataRecordStoreTests {
        private let checkIn = WellnessCheckIn(date: Date(timeIntervalSince1970: 100), feeling: .good)
        private let session = BreathingSession(start: Date(timeIntervalSince1970: 200), duration: 60)

        @Test func savesOnceHoweverOftenMerged() async throws {
            let store = try SwiftDataRecordStore(inMemory: true)
            let changes = RecordSet(checkIns: [checkIn], sessions: [session])
            try await store.merge(changes)
            try await store.merge(changes)
            #expect(try await store.records() == changes)
        }

        @Test func staysOutOfBackups() throws {
            let parent = URL.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: parent) }
            let folder = try SwiftDataRecordStore.storeURL(in: parent).deletingLastPathComponent()
            #expect(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        }

        @Test func deletionSticks() async throws {
            let store = try SwiftDataRecordStore(inMemory: true)
            let changes = RecordSet(checkIns: [checkIn], sessions: [session])
            try await store.merge(changes)
            try await store.merge(RecordSet(deletedIDs: [checkIn.id]))
            try await store.merge(changes)
            #expect(try await store.records() == RecordSet(sessions: [session], deletedIDs: [checkIn.id]))
        }
    }
#endif
