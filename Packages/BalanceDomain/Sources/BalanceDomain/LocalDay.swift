import Foundation

/// A calendar day as the person lived it, independent of time zone.
public struct LocalDay: Hashable, Codable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// The day containing `date` in `timeZone`.
    public init(containing date: Date, in timeZone: TimeZone) {
        let parts = Self.calendar(in: timeZone).dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
    }

    public static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    /// Whole days from `other` to this day. Day arithmetic runs in UTC, so daylight
    /// saving transitions cannot shift the result.
    public func days(since other: LocalDay) -> Int {
        Int((utcMidnight.timeIntervalSince(other.utcMidnight) / 86_400).rounded())
    }

    public func adding(days: Int) -> LocalDay {
        LocalDay(containing: utcMidnight.addingTimeInterval(Double(days) * 86_400), in: .gmt)
    }

    /// Midnight UTC on this day. Use it as a chart coordinate, never as a moment in time.
    public var utcMidnight: Date {
        let parts = DateComponents(year: year, month: month, day: day)
        return Self.calendar(in: .gmt).date(from: parts) ?? .distantPast
    }

    public var description: String {
        func pad(_ value: Int) -> String { value < 10 ? "0\(value)" : "\(value)" }
        return "\(year)-\(pad(month))-\(pad(day))"
    }

    private static func calendar(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
