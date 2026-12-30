import BalanceDomain
import Foundation
import Testing

@testable import BalanceAnalytics

@Suite struct SleepNightTests {
    private let builder = SleepNightBuilder(maximumGap: 2 * 3_600)

    @Test func nightBelongsToWakingDayAndExcludesAwakeTime() throws {
        let bedtime = at(today, -1)
        let nights = builder.nights(
            from: [
                sleep(.inBed, from: bedtime, hours: 8),
                sleep(.core, from: bedtime, hours: 4),
                sleep(.awake, from: at(today, 3), hours: 0.5),
                sleep(.rem, from: at(today, 3.5), hours: 3),
            ], timeZone: .gmt)
        let night = try #require(nights.first)
        #expect(nights.count == 1)
        #expect(night.day == today)
        #expect(night.timeAsleep == 7 * 3_600)
        let expected: [SleepStage: TimeInterval] = [.core: 14_400, .rem: 10_800]
        #expect(night.stageDurations == expected)
    }

    @Test func overlappingSegmentsAndSecondTrackerAreNotDoubleCounted() {
        let nights = builder.nights(
            from: [
                sleep(.core, from: at(today, 0), hours: 4),
                sleep(.core, from: at(today, 2), hours: 4),
                sleep(.asleepUnspecified, from: at(today, 0), hours: 5, source: ring),
            ], timeZone: .gmt)
        #expect(nights.map(\.timeAsleep) == [6 * 3_600])
        #expect(nights.map(\.source) == [watch])
    }

    @Test func napDoesNotReplaceTheNight() {
        let nights = builder.nights(
            from: [sleep(.core, from: at(today, 0), hours: 6), sleep(.core, from: at(today, 14), hours: 1)],
            timeZone: .gmt)
        #expect(nights.map(\.timeAsleep) == [6 * 3_600])
    }

    @Test func usesTheTimeZoneTheNightWasRecordedIn() {
        // Ends 03:00 UTC on 1 June, which is still 31 May in Los Angeles.
        let segment = sleep(.core, from: at(today, -4), hours: 7, zone: "America/Los_Angeles")
        #expect(builder.nights(from: [segment], timeZone: .gmt).map(\.day) == [today.adding(days: -1)])
    }
}
