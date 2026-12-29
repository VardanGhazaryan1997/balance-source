import BalanceDomain
import BalanceFeatures
import BalanceHealthKit
import BalanceMockData
import BalancePersistence
import BalanceSynchronization
import Foundation
import HealthKit
import OSLog
import WidgetKit

/// Chooses concrete implementations for both apps and connects them.
@MainActor
final class Composition {
    static let shared = Composition()

    let model: AppModel
    private let sync: RecordSync?
    /// HealthKit stops its queries when their store goes away.
    private let monitor: HealthKitChangeMonitor?

    private init() {
        #if DEBUG
            // Launch with `-MockScenario noData` (or any other case) to see that situation.
            // Release builds cannot show simulated data.
            if let name = UserDefaults.standard.string(forKey: "MockScenario"),
                let scenario = MockScenario(rawValue: name)
            {
                model = Self.sampleModel(scenario)
                sync = nil
                monitor = nil
                return
            }
        #endif

        let healthStore = HKHealthStore()
        let monitor = HealthKitChangeMonitor(store: healthStore)
        let (store, isTemporary) = Self.makeStore()
        let relay = Relay()
        let model = AppModel(
            provider: HealthKitDataProvider(store: healthStore), store: store, usesSampleData: false,
            storageIsTemporary: isTemporary, scheduler: NotificationReminderScheduler(),
            effects: AppEffects(
                glanceChanged: Self.updateWidgets,
                recordsChanged: { relay.sync?.send($0) },
                accessRequested: { relay.startMonitor?() }))
        let sync = RecordSync(
            onReceive: { changes in Task { await model.receive(changes) } },
            onActivate: {
                Task {
                    let monthAgo = Date().addingTimeInterval(-30 * 86_400)
                    if let records = try? await store.records() {
                        relay.sync?.catchUp(with: records.since(monthAgo))
                    }
                }
            })
        relay.sync = sync
        relay.startMonitor = { monitor.start(for: .usedByBalance) { await model.healthDataChanged() } }
        self.model = model
        self.sync = sync
        self.monitor = monitor
        sync.activate()
        relay.startMonitor?()
    }

    private nonisolated static func updateWidgets(_ snapshot: GlanceSnapshot) {
        do {
            if try GlanceStore.shared?.update(to: snapshot) == true {
                WidgetCenter.shared.reloadTimelines(ofKind: GlanceWidget.kind)
            }
        } catch {
            logger.error("Could not update widgets: \(error)")
        }
    }

    /// Never log health values or what a person entered.
    private nonisolated static let logger = Logger(subsystem: "Balance", category: "app")

    #if DEBUG
        private static func sampleModel(_ scenario: MockScenario) -> AppModel {
            let now = MockScenario.demoTime()
            return AppModel(
                provider: MockHealthDataProvider(scenario: scenario, now: now), store: InMemoryRecordStore(),
                usesSampleData: true, now: { now })
        }
    #endif

    /// If the database cannot be opened, the app still works, and says that entries will not be kept.
    private static func makeStore() -> (store: any RecordStoring, isTemporary: Bool) {
        do {
            return (try SwiftDataRecordStore(), false)
        } catch {
            logger.fault("Could not open the record store: \(error)")
            return (InMemoryRecordStore(), true)
        }
    }
}

/// Breaks the cycle between the model and the services that both call it and are called by it.
/// Both properties are set once, before anything can use them.
private final class Relay: @unchecked Sendable {
    var sync: RecordSync?
    var startMonitor: (@Sendable () -> Void)?
}
