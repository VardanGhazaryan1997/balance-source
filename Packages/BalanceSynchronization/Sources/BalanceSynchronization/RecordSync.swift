#if canImport(WatchConnectivity)
    import BalanceDomain
    import Foundation
    import WatchConnectivity

    /// Sends check-ins and breathing sessions between iPhone and Apple Watch.
    ///
    /// Transfers are queued by the system and arrive whenever the devices next meet. Merging is
    /// repeatable, so duplicates and changed order do no harm. Health measurements are not sent:
    /// each device reads its own health store.
    public final class RecordSync: NSObject, WCSessionDelegate, Sendable {
        private let onReceive: @Sendable (RecordSet) -> Void
        private let onActivate: @Sendable () -> Void

        /// - Parameter onActivate: Called when sending becomes possible. Send recent records then,
        ///   to cover changes made before the other app was installed.
        public init(
            onReceive: @escaping @Sendable (RecordSet) -> Void,
            onActivate: @escaping @Sendable () -> Void
        ) {
            self.onReceive = onReceive
            self.onActivate = onActivate
        }

        public func activate() {
            guard WCSession.isSupported() else { return }
            WCSession.default.delegate = self
            WCSession.default.activate()
        }

        public func send(_ changes: RecordSet) {
            guard isReachable else { return }
            for part in changes.parts(ofAtMost: RecordMessage.maximumItems) {
                if let message = try? RecordMessage.encode(part) { WCSession.default.transferUserInfo(message) }
            }
        }

        /// Sends `records` unless earlier messages are still waiting. Without this check, every
        /// launch would add to the queue while the other device is away.
        public func catchUp(with records: RecordSet) {
            guard isReachable, WCSession.default.outstandingUserInfoTransfers.isEmpty else { return }
            send(records)
        }

        private var isReachable: Bool {
            guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return false }
            #if os(iOS)
                return WCSession.default.isPaired && WCSession.default.isWatchAppInstalled
            #else
                return true
            #endif
        }

        public func session(
            _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
            error: (any Error)?
        ) {
            if activationState == .activated { onActivate() }
        }

        public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
            if let records = RecordMessage.decode(userInfo) { onReceive(records) }
        }

        #if os(iOS)
            public func sessionDidBecomeInactive(_ session: WCSession) {}

            /// The person switched to another watch. Connect to it.
            public func sessionDidDeactivate(_ session: WCSession) {
                session.activate()
            }
        #endif
    }
#endif
