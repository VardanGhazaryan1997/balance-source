#if canImport(HealthKit)
    import BalanceDomain
    import Foundation
    import HealthKit

    /// Wakes the app when new health data arrives.
    ///
    /// The system decides when that happens, at most hourly for the kinds Balance reads. Start it
    /// at every launch, before launching finishes, or HealthKit cannot deliver what woke the app.
    /// It works only on physical devices. Keep the monitor for as long as updates are wanted, because
    /// its queries end with its health store.
    public struct HealthKitChangeMonitor: Sendable {
        private let store: HKHealthStore

        public init(store: HKHealthStore = HKHealthStore()) {
            self.store = store
        }

        public func start(for kinds: Set<HealthDataKind>, onChange: @escaping @Sendable () async -> Void) {
            guard HKHealthStore.isHealthDataAvailable() else { return }
            for kind in kinds {
                let type = kind.sampleType
                let query = HKObserverQuery(sampleType: type, predicate: nil) { _, completion, error in
                    // HealthKit stops waking apps that repeatedly fail to call this.
                    nonisolated(unsafe) let finish = completion
                    guard error == nil else { return finish() }
                    Task {
                        await onChange()
                        finish()
                    }
                }
                store.execute(query)
                // Both fail until access has been requested. Start again after that.
                store.enableBackgroundDelivery(for: type, frequency: .hourly) { _, _ in }
            }
        }
    }
#endif
