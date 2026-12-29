import Foundation

/// Situations the interface and analytics must handle.
public enum MockScenario: String, CaseIterable, Sendable {
    /// Five weeks of complete data, with today inside the usual range.
    case steadyMonth
    /// As above, but last night's HRV is low and resting heart rate is high.
    case unusualNight
    /// Five weeks of data. HRV was lower and resting heart rate higher during the last week.
    case demandingWeek
    /// Only six days of history.
    case newUser
    /// Several nights in the last month were not recorded.
    case missingNights
    /// Nothing recorded for the last three days.
    case staleData
    /// Nothing readable. Refused access looks exactly like this.
    case noData
}

extension MockScenario {
    /// 10:09 on the current day. Demo builds use it as "now", because at 3 a.m. the simulated
    /// night would only be half over.
    public static func demoTime(on date: Date = Date(), in timeZone: TimeZone = .current) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(bySettingHour: 10, minute: 9, second: 0, of: date) ?? date
    }
}
