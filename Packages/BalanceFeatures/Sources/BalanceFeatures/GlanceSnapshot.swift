import BalanceDesignSystem
import BalanceDomain
import Foundation

/// The small amount of information that widgets and complications show.
///
/// The app writes it and the widget only reads it, so widgets never query health data.
public struct GlanceSnapshot: Codable, Equatable, Sendable {
    /// When this content stops being current. From then on widgets show `content(at:)` as stale.
    public let currentUntil: Date?
    public let headline: String
    public let value: String?
    public let status: String
    public let statusSymbol: String
    public let tone: Tone?
    public let band: RangeBandGeometry?
    public let measuredAt: Date?
    public let isSimulated: Bool

    public init(
        currentUntil: Date?, headline: String, value: String?, status: String, statusSymbol: String,
        tone: Tone?, band: RangeBandGeometry?, measuredAt: Date?, isSimulated: Bool
    ) {
        self.currentUntil = currentUntil
        self.headline = headline
        self.value = value
        self.status = status
        self.statusSymbol = statusSymbol
        self.tone = tone
        self.band = band
        self.measuredAt = measuredAt
        self.isSimulated = isSimulated
    }

    public static let empty = GlanceSnapshot(
        currentUntil: nil, headline: "Open Balance", value: nil, status: "No data", statusSymbol: "minus",
        tone: nil, band: nil, measuredAt: nil, isSimulated: false)

    /// What to show at `date`. An old comparison is removed instead of being shown as current.
    public func content(at date: Date) -> GlanceSnapshot {
        guard let currentUntil, date > currentUntil else { return self }
        return GlanceSnapshot(
            currentUntil: nil, headline: "No recent measurements", value: value, status: "Not recent",
            statusSymbol: "clock", tone: nil, band: nil, measuredAt: measuredAt, isSimulated: isSimulated)
    }
}

/// Keeps the snapshot in a file that the app and its widgets share.
public struct GlanceStore: Sendable {
    private let file: URL

    public init(directory: URL) {
        file = directory.appendingPathComponent("glance.json")
    }

    public func read() -> GlanceSnapshot {
        guard let data = try? Data(contentsOf: file),
            let snapshot = try? JSONDecoder().decode(GlanceSnapshot.self, from: data)
        else { return .empty }
        return snapshot
    }

    public func write(_ snapshot: GlanceSnapshot) throws {
        let data = try JSONEncoder().encode(snapshot)
        #if os(iOS) || os(watchOS)
            // Lock Screen widgets have to read this after the first unlock.
            try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            // It holds a health value, which must not reach iCloud Backup. Writing replaces the
            // file, so this is needed every time.
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var written = file
            try written.setResourceValues(values)
        #else
            try data.write(to: file, options: .atomic)
        #endif
    }

    /// Writes only when something changed. Returns whether widgets need to reload, because the
    /// system limits how often they may.
    public func update(to snapshot: GlanceSnapshot) throws -> Bool {
        guard read() != snapshot else { return false }
        try write(snapshot)
        return true
    }

    public func delete() {
        try? FileManager.default.removeItem(at: file)
    }
}
