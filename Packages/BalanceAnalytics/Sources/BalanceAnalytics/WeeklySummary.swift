import BalanceDomain
import Foundation

/// This week next to the week before, described without judgement.
public struct WeeklySummary: Equatable, Sendable {
    public struct Change: Equatable, Sendable {
        public let metric: DailyMetric
        public let thisWeek: Double
        public let lastWeek: Double
    }

    public let changes: [Change]
    /// Typical distance of falling-asleep times from their middle, in seconds.
    /// `nil` without enough nights.
    public let bedtimeVariation: TimeInterval?

    public var isEmpty: Bool { changes.isEmpty && bedtimeVariation == nil }
}

public struct WeeklySummaryBuilder: Sendable {
    /// Fewer days than this say little about a week. An engineering default, not a finding.
    public static let minimumDays = 4

    public init() {}

    public func summary(
        daily: [DailyMetric: [DailyValue]], nights: [SleepNight], today: LocalDay, timeZone: TimeZone
    ) -> WeeklySummary {
        let changes = DailyMetric.allCases.compactMap { metric -> WeeklySummary.Change? in
            let values = daily[metric] ?? []
            guard let current = median(of: values, ages: 0...6, today: today),
                let previous = median(of: values, ages: 7...13, today: today)
            else { return nil }
            return WeeklySummary.Change(metric: metric, thisWeek: current, lastWeek: previous)
        }
        let recentNights = nights.filter { (0...6).contains(today.days(since: $0.day)) }
        return WeeklySummary(
            changes: changes, bedtimeVariation: bedtimeVariation(of: recentNights, timeZone: timeZone))
    }

    private func median(of values: [DailyValue], ages: ClosedRange<Int>, today: LocalDay) -> Double? {
        let selected = values.filter { ages.contains(today.days(since: $0.day)) }
        guard selected.count >= Self.minimumDays else { return nil }
        return Statistics.quantile(0.5, of: selected.map(\.value))
    }

    /// Median absolute deviation of clock times. Times are measured from the noon before, so
    /// 23:50 and 00:10 are twenty minutes apart.
    private func bedtimeVariation(of nights: [SleepNight], timeZone: TimeZone) -> TimeInterval? {
        guard nights.count >= Self.minimumDays else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let secondsAfterNoon = nights.map { night -> Double in
            let parts = calendar.dateComponents([.hour, .minute], from: night.interval.start)
            let seconds = Double((parts.hour ?? 0) * 3_600 + (parts.minute ?? 0) * 60)
            return (seconds + 43_200).truncatingRemainder(dividingBy: 86_400)
        }
        guard let middle = Statistics.quantile(0.5, of: secondsAfterNoon) else { return nil }
        return Statistics.quantile(0.5, of: secondsAfterNoon.map { abs($0 - middle) })
    }
}
