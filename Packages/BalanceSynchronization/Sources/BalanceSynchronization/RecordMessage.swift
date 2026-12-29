import BalanceDomain
import Foundation

/// Wraps records in the property-list dictionary that WatchConnectivity carries.
enum RecordMessage {
    private static let key = "records.v1"

    /// WatchConnectivity refuses large messages. This keeps every message under 60,000 bytes.
    static let maximumItems = 400

    static func encode(_ records: RecordSet) throws -> [String: Any] {
        [key: try JSONEncoder().encode(records)]
    }

    /// `nil` for anything that is not a record message, including one from a newer version.
    static func decode(_ message: [String: Any]) -> RecordSet? {
        guard let data = message[key] as? Data,
            let records = try? JSONDecoder().decode(RecordSet.self, from: data)
        else { return nil }
        // Merged records stay forever, so an impossible one must not get in.
        return RecordSet(
            checkIns: records.checkIns, sessions: records.sessions.filter { (0...86_400).contains($0.duration) },
            deletedIDs: records.deletedIDs)
    }
}
