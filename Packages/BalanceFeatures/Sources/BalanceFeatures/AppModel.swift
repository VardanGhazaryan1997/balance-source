import BalanceDomain
import Foundation
import Observation

/// What the rest of the system should do when something changes. The apps connect these to
/// widgets and WatchConnectivity.
public struct AppEffects: Sendable {
    public var glanceChanged: @Sendable (GlanceSnapshot) -> Void
    public var recordsChanged: @Sendable (RecordSet) -> Void
    /// The person has just answered the permission request.
    public var accessRequested: @Sendable () -> Void

    public init(
        glanceChanged: @escaping @Sendable (GlanceSnapshot) -> Void = { _ in },
        recordsChanged: @escaping @Sendable (RecordSet) -> Void = { _ in },
        accessRequested: @escaping @Sendable () -> Void = {}
    ) {
        self.glanceChanged = glanceChanged
        self.recordsChanged = recordsChanged
        self.accessRequested = accessRequested
    }
}

/// The state shared by all screens of one app.
@MainActor
@Observable
public final class AppModel {
    public enum Access: Equatable, Sendable {
        case checking
        case needsPermission
        /// The person has answered. Whether they allowed reading is not known.
        case ready
    }

    public private(set) var access: Access = .checking
    public private(set) var records = RecordSet()
    /// Set when saving failed, so that a lost check-in is never silent.
    public var saveFailed = false
    /// Set when the database could not be opened, so that new entries last only until the app closes.
    public var storageIsTemporary: Bool
    public private(set) var reminders: ReminderPreferences
    /// Set when reminders are wanted but notifications are not allowed.
    public private(set) var remindersBlocked = false

    public let today: TodayModel
    public let trends: TrendsModel
    /// Sample data needs no permission.
    public let usesSampleData: Bool

    private let provider: any HealthDataProviding
    private let store: any RecordStoring
    private let scheduler: (any ReminderScheduling)?
    private let defaults: UserDefaults
    private let effects: AppEffects
    private let now: @Sendable () -> Date
    @ObservationIgnored private var scheduling: Task<Void, Never>?
    private static let remindersKey = "reminders.v1"

    public init(
        provider: any HealthDataProviding, store: any RecordStoring, usesSampleData: Bool,
        storageIsTemporary: Bool = false,
        scheduler: (any ReminderScheduling)? = nil, defaults: UserDefaults = .standard,
        effects: AppEffects = AppEffects(), locale: Locale = .autoupdatingCurrent,
        timeZone: TimeZone = .autoupdatingCurrent,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.store = store
        self.usesSampleData = usesSampleData
        self.storageIsTemporary = storageIsTemporary
        self.scheduler = scheduler
        self.defaults = defaults
        self.effects = effects
        self.now = now
        today = TodayModel(
            provider: provider, locale: locale, timeZone: timeZone, onGlance: effects.glanceChanged, now: now)
        trends = TrendsModel(provider: provider, locale: locale, timeZone: timeZone, now: now)
        reminders =
            defaults.data(forKey: Self.remindersKey)
            .flatMap { try? JSONDecoder().decode(ReminderPreferences.self, from: $0) }
            ?? ReminderPreferences()
    }

    /// Call whenever the app becomes active.
    public func refresh() async {
        if let stored = try? await store.records() { records = stored }
        if access != .ready { await checkAccess() }
        // If the question itself fails, show the screens. They explain missing data and offer a retry.
        if access == .checking { access = .ready }
        guard access == .ready else { return }
        await today.load()
        // Notifications may have been allowed or refused in Settings since the last visit.
        if !reminders.reminders.isEmpty { await scheduleReminders() }
    }

    /// New health data arrived, possibly while the app is in the background.
    public func healthDataChanged() async {
        if access == .checking { await checkAccess() }
        guard access == .ready else { return }
        await today.loadInBackground()
    }

    public func requestAccess() async {
        // An error leaves the person's answer unknown, which the empty state explains.
        try? await provider.requestReadAccess(for: .usedByBalance)
        access = .ready
        effects.accessRequested()
        await today.load()
    }

    private func checkAccess() async {
        if usesSampleData {
            access = .ready
            return
        }
        guard let status = try? await provider.readAccessStatus(for: .usedByBalance) else { return }
        access = status == .notYetRequested ? .needsPermission : .ready
    }

    // MARK: - Records

    public func checkIn(_ feeling: Feeling) async {
        await apply(RecordSet(checkIns: [WellnessCheckIn(date: now(), feeling: feeling)]))
    }

    /// Sessions of a few seconds are treated as cancelled.
    public func finishBreathing(startedAt start: Date, duration: TimeInterval) async {
        guard duration >= 15 else { return }
        await apply(RecordSet(sessions: [BreathingSession(start: start, duration: duration)]))
    }

    public func deleteRecord(_ id: UUID) async {
        await apply(RecordSet(deletedIDs: [id]))
    }

    /// Deletes everything Balance stored. Data in the Health app is not touched.
    public func deleteAllData() async {
        // The other device may have added something since the last refresh.
        let stored = (try? await store.records()) ?? records
        await apply(stored.deletingAll())
        effects.glanceChanged(.empty)
        await setReminders(ReminderPreferences())
    }

    /// Records from the other device. They are not sent back.
    public func receive(_ changes: RecordSet) async {
        if let merged = try? await store.merge(changes) { records = merged }
    }

    private func apply(_ changes: RecordSet) async {
        do {
            records = try await store.merge(changes)
            effects.recordsChanged(changes)
        } catch {
            saveFailed = true
        }
    }

    // MARK: - Reminders

    public func setReminders(_ preferences: ReminderPreferences) async {
        reminders = preferences
        defaults.set(try? JSONEncoder().encode(preferences), forKey: Self.remindersKey)
        await scheduleReminders()
    }

    /// One change at a time, and always with the latest choice. Otherwise, turning a reminder off
    /// while the system still asks for permission could leave it scheduled.
    private func scheduleReminders() async {
        guard let scheduler else { return }
        let previous = scheduling
        let task = Task {
            await previous?.value
            remindersBlocked = await !scheduler.schedule(reminders.reminders)
        }
        scheduling = task
        await task.value
    }
}
