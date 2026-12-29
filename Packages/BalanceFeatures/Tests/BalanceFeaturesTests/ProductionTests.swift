import BalanceDomain
import BalanceMockData
import Foundation
import Testing

@testable import BalanceFeatures

private let now = Date(timeIntervalSince1970: 1_780_308_000)  // 2026-06-01 10:00 UTC
private let english = Locale(identifier: "en_US")

/// A health store that can be locked, counts readings and can hold them back.
private actor ControlledProvider: HealthDataProviding {
    struct Locked: Error {}

    private let base = MockHealthDataProvider(scenario: .steadyMonth, now: now, timeZone: .gmt)
    private var isLocked = false
    private var isStatusBroken = false
    private(set) var reads = 0

    func setLocked(_ value: Bool) { isLocked = value }
    func setStatusBroken(_ value: Bool) { isStatusBroken = value }

    func readAccessStatus(for kinds: Set<HealthDataKind>) throws -> ReadAccessStatus {
        if isStatusBroken { throw Locked() }
        return .requested
    }

    func requestReadAccess(for kinds: Set<HealthDataKind>) {}

    func quantities(_ metric: HealthMetric, in interval: DateInterval) async throws -> [QuantityMeasurement] {
        if isLocked { throw Locked() }
        return await base.quantities(metric, in: interval)
    }

    func sleepSegments(in interval: DateInterval) async throws -> [SleepSegment] {
        reads += 1
        if isLocked { throw Locked() }
        // Gives other requests time to arrive while this one runs.
        try? await Task.sleep(for: .milliseconds(20))
        return await base.sleepSegments(in: interval)
    }

    func changes(
        for kind: HealthDataKind, since anchor: HealthSyncAnchor?, limit: Int
    ) async throws -> HealthChangeBatch {
        try await base.changes(for: kind, since: anchor, limit: limit)
    }
}

/// Holds the first request back until released, like a permission question nobody has answered.
private actor SlowScheduler: ReminderScheduling {
    private(set) var scheduled: [Reminder] = []
    private(set) var calls = 0
    private var gate: CheckedContinuation<Void, Never>?

    func schedule(_ reminders: [Reminder]) async -> Bool {
        calls += 1
        if calls == 1 { await withCheckedContinuation { gate = $0 } }
        scheduled = reminders
        return true
    }

    func release() { gate?.resume() }
}

@MainActor
@Suite struct ReliabilityTests {
    private func makeModel(
        _ provider: any HealthDataProviding, store: any RecordStoring = InMemoryRecordStore(),
        scheduler: (any ReminderScheduling)? = nil, effects: AppEffects = AppEffects()
    ) throws -> AppModel {
        AppModel(
            provider: provider, store: store, usesSampleData: false, scheduler: scheduler,
            defaults: try #require(UserDefaults(suiteName: UUID().uuidString)), effects: effects, locale: english,
            timeZone: .gmt, now: { now })
    }

    @Test func burstOfUpdatesReadsAtMostTwice() async throws {
        let provider = ControlledProvider()
        let model = TodayModel(provider: provider, locale: english, timeZone: .gmt, now: { now })
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<20 { group.addTask { await model.load() } }
        }
        #expect(await provider.reads <= 2)
        await model.load()
        #expect(await provider.reads <= 3)
    }

    @Test func lockedDeviceKeepsWhatIsShown() async throws {
        let provider = ControlledProvider()
        let model = try makeModel(provider)
        await model.refresh()
        let shown = model.today.phase
        await provider.setLocked(true)
        await model.healthDataChanged()
        #expect(model.today.phase == shown)
        // Someone who opens the app and gets nothing has to be told.
        await model.refresh()
        #expect(model.today.phase == .failed)
        await provider.setLocked(false)
        await model.refresh()
        #expect(model.today.phase == shown)
    }

    @Test func brokenPermissionCheckDoesNotBlockTheApp() async throws {
        let provider = ControlledProvider()
        await provider.setStatusBroken(true)
        let model = try makeModel(provider)
        await model.healthDataChanged()
        #expect(model.access == .checking)
        await model.refresh()
        #expect(model.access == .ready)
    }

    @Test func turningAReminderOffQuicklyLeavesNothingScheduled() async throws {
        let scheduler = SlowScheduler()
        let model = try makeModel(ControlledProvider(), scheduler: scheduler)
        let on = Task { await model.setReminders(ReminderPreferences(breathing: true)) }
        while await scheduler.calls == 0 { try await Task.sleep(for: .milliseconds(1)) }
        let off = Task { await model.setReminders(ReminderPreferences()) }
        while model.reminders.breathing { try await Task.sleep(for: .milliseconds(1)) }
        // The second request must still be waiting. Give a wrong implementation time to overtake.
        for _ in 0..<20 where await scheduler.calls == 1 { try await Task.sleep(for: .milliseconds(5)) }
        await scheduler.release()
        await on.value
        await off.value
        #expect(await scheduler.scheduled.isEmpty)
    }

    @Test func deletingAlsoRemovesWhatTheScreenHasNotSeen() async throws {
        let store = InMemoryRecordStore()
        let model = try makeModel(ControlledProvider(), store: store)
        // Arrived from the watch while the app was in the background.
        await store.merge(RecordSet(checkIns: [WellnessCheckIn(date: now, feeling: .low)]))
        await model.deleteAllData()
        #expect(await store.records().checkIns.isEmpty)
    }

    @Test func updatesStartAfterPermission() async throws {
        let (events, continuation) = AsyncStream.makeStream(of: Void.self)
        let model = try makeModel(
            ControlledProvider(), effects: AppEffects(accessRequested: { continuation.yield() }))
        await model.requestAccess()
        continuation.finish()
        var count = 0
        for await _ in events { count += 1 }
        #expect(count == 1)
    }
}

@Suite struct GlanceFileTests {
    @Test func reloadsOnlyOnChangeAndSurvivesDamage() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = GlanceStore(directory: directory)
        let snapshot = GlanceSnapshot(
            currentUntil: now, headline: "Usual", value: "52 ms", status: "Usual", statusSymbol: "equal", tone: .calm,
            band: nil, measuredAt: now, isSimulated: true)
        #expect(try store.update(to: snapshot))
        #expect(try !store.update(to: snapshot))
        try Data("{\"value\":".utf8).write(to: directory.appendingPathComponent("glance.json"))
        #expect(store.read() == .empty)
        #expect(try store.update(to: snapshot))
        #expect(store.read() == snapshot)
    }
}

/// Every simulated situation in unusual places and languages.
@MainActor
@Suite struct EverySituationTests {
    nonisolated static let places = [
        ("Asia/Tbilisi", "ka_GE"), ("America/Los_Angeles", "en_US"), ("Asia/Riyadh", "ar_SA"),
        ("Asia/Kathmandu", "ne_NP"), ("Pacific/Kiritimati", "de_DE"), ("Asia/Bangkok", "th_TH@calendar=buddhist"),
    ]

    @Test(arguments: MockScenario.allCases, places)
    func screensAreConsistent(scenario: MockScenario, place: (zone: String, locale: String)) async throws {
        let zone = try #require(TimeZone(identifier: place.zone))
        let locale = Locale(identifier: place.locale)
        for offset in stride(from: 0.0, to: 86_400, by: 3 * 3_600) {
            let moment = now.addingTimeInterval(offset)
            let provider = MockHealthDataProvider(scenario: scenario, now: moment, timeZone: zone)
            let today = TodayModel(provider: provider, locale: locale, timeZone: zone, now: { moment })
            let trends = TrendsModel(provider: provider, locale: locale, timeZone: zone, now: { moment })
            await today.load()
            await trends.load()
            guard case .loaded(let state) = today.phase, case .loaded(let trend) = trends.phase else {
                Issue.record("Did not load")
                return
            }
            #expect(state.rows.count == 4 && trend.rows.count == 4)
            #expect(state.isSimulated == (scenario != .noData))
            for row in state.rows {
                #expect(!row.status.isEmpty && !row.explanation.isEmpty)
                #expect((row.value == nil) == (row.measured == nil))
                if let band = row.band {
                    #expect(0 <= band.rangeStart && band.rangeStart <= band.rangeEnd && band.rangeEnd <= 1)
                    #expect((0...1).contains(band.marker))
                }
            }
        }
    }
}
