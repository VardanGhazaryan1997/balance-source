import BalanceDomain
import Foundation
import Testing

@testable import BalanceAnalytics

@Suite struct WeeklySummaryTests {
    private func summary(_ valuesByAge: [Int: Double], nights: [SleepNight] = []) -> WeeklySummary {
        let values = valuesByAge.map { age, value in
            let day = today.adding(days: -age)
            return DailyValue(
                metric: .restingHeartRate, day: day, value: value, measurementDates: [at(day, 7)],
                provenance: .simulated)
        }
        return WeeklySummaryBuilder().summary(
            daily: [.restingHeartRate: values], nights: nights, today: today, timeZone: .gmt)
    }

    /// A night that starts `hour` hours after midnight UTC on the waking day.
    private func night(age: Int, startingAt hour: Double) -> SleepNight {
        let day = today.adding(days: -age)
        return SleepNight(
            day: day, interval: DateInterval(start: at(day, hour), duration: 6 * 3_600),
            timeAsleep: 6 * 3_600, stageDurations: [:], source: watch, provenance: .simulated)
    }

    @Test func comparesMediansOfTwoWeeks() {
        let values = Dictionary(uniqueKeysWithValues: (0...13).map { ($0, $0 < 7 ? 60.0 : 55.0) })
        #expect(
            summary(values.merging([2: 190]) { $1 }).changes
                == [WeeklySummary.Change(metric: .restingHeartRate, thisWeek: 60, lastWeek: 55)])
    }

    @Test func staysSilentWithTooFewDays() {
        #expect(summary([0: 60, 1: 60, 2: 60, 7: 55, 8: 55, 9: 55, 10: 55]).isEmpty)
    }

    @Test func bedtimesAroundMidnightAreClose() {
        // 23:50, 00:10, 23:50, 00:10. The middle is midnight, and each is ten minutes away.
        let nights = [-1.0 / 6, 1.0 / 6, -1.0 / 6, 1.0 / 6].enumerated()
            .map { night(age: $0.offset, startingAt: $0.element) }
        #expect(summary([:], nights: nights).bedtimeVariation == 600)
    }
}
