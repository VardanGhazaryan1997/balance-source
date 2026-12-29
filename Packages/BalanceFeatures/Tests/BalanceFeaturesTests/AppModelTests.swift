import BalanceDomain
import BalanceMockData
import Foundation
import Testing

@testable import BalanceFeatures

private let now = Date(timeIntervalSince1970: 1_780_308_000)  // 2026-06-01 10:00 UTC

private actor Recorder {
    private(set) var reminders: [[Reminder]] = []
    func add(_ value: [Reminder]) { reminders.append(value) }
}

private struct FakeScheduler: ReminderScheduling {
    let recorder: Recorder
    let isAllowed: Bool
    func schedule(_ reminders: [Reminder]) async -> Bool {
        await recorder.add(reminders)
        return isAllowed || reminders.isEmpty
    }
}

private struct BrokenStore: RecordStoring {
    struct Failure: Error {}
    func records() throws -> RecordSet { throw Failure() }
    func merge(_ changes: RecordSet) throws -> RecordSet { throw Failure() }
}

@MainActor
@Suite struct AppModelTests {
    private func makeModel(
        store: any RecordStoring = InMemoryRecordStore(), usesSampleData: Bool = true,
        scheduler: (any ReminderScheduling)? = nil, defaults: UserDefaults? = nil,
        effects: AppEffects = AppEffects()
    ) throws -> AppModel {
        AppModel(
            provider: MockHealthDataProvider(scenario: .steadyMonth, now: now, timeZone: .gmt), store: store,
            usesSampleData: usesSampleData, scheduler: scheduler,
            defaults: try defaults ?? #require(UserDefaults(suiteName: UUID().uuidString)), effects: effects,
            locale: Locale(identifier: "en_US"), timeZone: .gmt, now: { now })
    }

    @Test func asksForPermissionBeforeReading() async throws {
        let model = try makeModel(usesSampleData: false)
        await model.refresh()
        #expect(model.access == .needsPermission)
        #expect(model.today.phase == .loading)
        await model.requestAccess()
        #expect(model.access == .ready)
        #expect(model.today.phase != .loading)
    }

    @Test func checkInIsSavedAndSentOnce() async throws {
        let store = InMemoryRecordStore()
        let (sent, continuation) = AsyncStream.makeStream(of: RecordSet.self)
        let model = try makeModel(
            store: store, effects: AppEffects(recordsChanged: { continuation.yield($0) }))
        await model.checkIn(.good)
        await model.receive(RecordSet(checkIns: [WellnessCheckIn(date: now, feeling: .low)]))
        continuation.finish()
        #expect(model.records.checkIns.count == 2)
        #expect(await store.records() == model.records)
        // What arrives from the other device must not be echoed back.
        var feelings: [Feeling] = []
        for await changes in sent { feelings += changes.checkIns.map(\.feeling) }
        #expect(feelings == [.good])
    }

    @Test func failedSaveIsReported() async throws {
        let model = try makeModel(store: BrokenStore())
        await model.checkIn(.good)
        #expect(model.saveFailed)
        #expect(model.records.checkIns.isEmpty)
    }

    @Test func cancelledBreathingIsNotRecorded() async throws {
        let model = try makeModel()
        await model.finishBreathing(startedAt: now, duration: 5)
        #expect(model.records.sessions.isEmpty)
        await model.finishBreathing(startedAt: now, duration: 60)
        #expect(model.records.sessions.map(\.duration) == [60])
    }

    @Test func remindersAreOffUntilChosenAndRemembered() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let recorder = Recorder()
        let model = try makeModel(
            scheduler: FakeScheduler(recorder: recorder, isAllowed: false), defaults: defaults)
        #expect(model.reminders.reminders.isEmpty)
        await model.setReminders(ReminderPreferences(breathing: true, breathingMinute: 21 * 60 + 30))
        #expect(model.remindersBlocked)
        let scheduled = try #require(await recorder.reminders.last?.first)
        #expect(scheduled.hour == 21 && scheduled.minute == 30 && scheduled.weekday == nil)
        #expect(try makeModel(defaults: defaults).reminders.breathing)
    }

    @Test func deletingEverythingClearsWidgetsAndReminders() async throws {
        let (glances, continuation) = AsyncStream.makeStream(of: GlanceSnapshot.self)
        let model = try makeModel(effects: AppEffects(glanceChanged: { continuation.yield($0) }))
        await model.refresh()
        await model.checkIn(.neutral)
        await model.setReminders(ReminderPreferences(weeklySummary: true))
        await model.deleteAllData()
        continuation.finish()
        var all: [GlanceSnapshot] = []
        for await glance in glances { all.append(glance) }
        #expect(all.first?.value != nil)
        #expect(all.last == .empty)
        #expect(model.records.checkIns.isEmpty)
        #expect(model.reminders == ReminderPreferences())
    }
}

@MainActor
@Suite struct TrendsModelTests {
    @Test func switchesPeriodWithoutLosingGaps() async throws {
        let model = TrendsModel(
            provider: MockHealthDataProvider(scenario: .missingNights, now: now, timeZone: .gmt),
            locale: Locale(identifier: "en_US"), timeZone: .gmt, now: { now })
        await model.load()
        func row() throws -> TrendsViewState.Row {
            guard case .loaded(let state) = model.phase else { throw CancellationError() }
            #expect(state.isSimulated)
            return try #require(state.rows.first { $0.metric == .overnightHRV })
        }
        #expect(try row().coverage == "23 of 30 days")
        model.period = .week
        #expect(try row().coverage == "5 of 7 days")
        #expect(Set(try row().trend.points.map(\.segment)).count == 2)
    }
}

@Suite struct GlanceTests {
    private let snapshot = GlanceSnapshot(
        currentUntil: now, headline: "In your usual range", value: "52 ms", status: "Usual",
        statusSymbol: "equal", tone: .calm, band: nil, measuredAt: now.addingTimeInterval(-86_400),
        isSimulated: true)

    @Test func oldComparisonIsNeverShownAsCurrent() {
        #expect(snapshot.content(at: now) == snapshot)
        let stale = snapshot.content(at: now.addingTimeInterval(1))
        #expect(stale.status == "Not recent")
        #expect(stale.tone == nil && stale.isSimulated)
    }

    @Test func storeRoundTripsAndToleratesMissingFile() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GlanceStore(directory: directory)
        #expect(store.read() == .empty)
        try store.write(snapshot)
        #expect(store.read() == snapshot)
        store.delete()
        #expect(store.read() == .empty)
    }
}

@Suite struct BreathingPatternTests {
    @Test func breathesInThenOut() {
        let pattern = BreathingPattern(inhale: 4, exhale: 6)
        #expect(pattern.phase(at: 0) == .inhale)
        #expect(pattern.phase(at: 4) == .exhale)
        #expect(pattern.phase(at: 10) == .inhale)
        #expect(abs(pattern.fullness(at: 0)) < 1e-9)
        #expect(abs(pattern.fullness(at: 4) - 1) < 1e-9)
        #expect(abs(pattern.fullness(at: 7) - 0.5) < 1e-9)
    }
}
