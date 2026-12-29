import BalanceDomain
import Foundation
import Testing

@testable import BalanceAnalytics

/// Hostile and random input. The rules checked here must hold whatever a health store contains.
@Suite struct RandomHistoryTests {
    private static let zones = [
        "UTC", "Asia/Tbilisi", "America/Los_Angeles", "Asia/Kathmandu", "Pacific/Kiritimati", "Pacific/Pago_Pago",
        "Australia/Lord_Howe",
    ]

    private func history(seed: UInt64, now: Date) -> HealthHistory {
        var random = SeededGenerator(seed: seed)
        let sources = [watch, ring, MeasurementSource(name: "", bundleIdentifier: "")]
        let oddValues = [.nan, .infinity, -.infinity, 0, -1, 1e308, .leastNonzeroMagnitude]
        func start() -> Date { now.addingTimeInterval(.random(in: -40 * 86_400...3 * 86_400, using: &random)) }
        func zone() -> String? {
            [nil, "Not/AZone", Self.zones.randomElement(using: &random)].randomElement(using: &random)!
        }

        var quantities = (0..<Int.random(in: 0...600, using: &random)).map { _ in
            sample(
                HealthMetric.allCases.randomElement(using: &random)!,
                Int.random(in: 0..<8, using: &random) == 0
                    ? oddValues.randomElement(using: &random)! : .random(in: 1...320, using: &random),
                at: start(), lasting: .random(in: 0...900, using: &random), zone: zone(),
                source: sources.randomElement(using: &random)!)
        }
        quantities += quantities.prefix(40)
        let segments = (0..<Int.random(in: 0...200, using: &random)).map { _ in
            sleep(
                SleepStage.allCases.randomElement(using: &random)!, from: start(),
                hours: .random(in: 0...5, using: &random), zone: zone(), source: sources.randomElement(using: &random)!)
        }
        return HealthHistory(quantities: quantities, sleep: segments)
    }

    @Test(arguments: 0..<200) func rulesHoldForAnyHistory(seed: UInt64) throws {
        let now = at(today, 10).addingTimeInterval(Double(seed) * 5_000_000)
        let zone = try #require(TimeZone(identifier: Self.zones[Int(seed) % Self.zones.count]))
        let history = history(seed: seed, now: now)
        let analyzer = DailyAnalyzer(makeID: { UUID(uuidString: "00000000-0000-0000-0000-000000000000")! })
        let analysis = analyzer.analyze(history, now: now, timeZone: zone)

        for (metric, values) in analysis.history {
            #expect(values.map(\.day) == Set(values.map(\.day)).sorted(), "one value a day, in order: \(metric)")
            #expect(values.allSatisfy { $0.value.isFinite && $0.value > 0 })
        }
        for night in analysis.nights {
            #expect(night.timeAsleep <= night.interval.duration + 0.001)
            #expect(night.timeAsleep >= analyzer.configuration.minimumNight)
        }
        for assessment in analysis.comparisons.values {
            guard case .available(let comparison) = assessment.outcome else { continue }
            let reading = try #require(assessment.reading)
            #expect(reading.lastMeasured <= now)
            #expect(now.timeIntervalSince(reading.lastMeasured) <= analyzer.configuration.maximumReadingAge)
            #expect(comparison.baseline.lastDay < reading.day)
            #expect(comparison.baseline.usualRange.contains(comparison.baseline.median))
        }
        for sign in analysis.recovery.signs { #expect(sign.average.isFinite && sign.usual.lowerBound > 0) }
        #expect(analysis.stress.outcome == .unavailable(.methodNotValidated))

        var random = SeededGenerator(seed: seed)
        let shuffled = HealthHistory(
            quantities: history.quantities.shuffled(using: &random), sleep: history.sleep.shuffled(using: &random))
        #expect(analyzer.analyze(shuffled, now: now, timeZone: zone) == analysis, "order must not matter")
    }

    /// Three months with a sample every few minutes, far more than an Apple Watch writes.
    @Test(.timeLimit(.minutes(1))) func handlesAHeavyStore() {
        var random = SeededGenerator(seed: 1)
        let quantities = (0..<60_000).map { index in
            sample(
                [.heartRateVariabilitySDNN, .respiratoryRate, .restingHeartRate][index % 3],
                .random(in: 40...60, using: &random), at: at(today, 10 - Double(index) * 91 * 24 / 60_000))
        }
        let segments = (0..<91 * 40).map { index in
            sleep(.core, from: at(today.adding(days: -(index / 40)), Double(index % 40) / 5), hours: 0.2)
        }
        let summary = DailyAnalyzer().summarize(HealthHistory(quantities: quantities, sleep: segments), timeZone: .gmt)
        #expect(summary.nights.count == 91)
    }

    @Test func napAloneIsNotANight() {
        let history = HealthHistory(quantities: [], sleep: [sleep(.core, from: at(today, 14), hours: 1)])
        #expect(DailyAnalyzer().analyze(history, now: at(today, 18), timeZone: .gmt).nights.isEmpty)
    }

    @Test(arguments: [
        ("2026-03-29", "Europe/Berlin"), ("2026-10-25", "Europe/Berlin"), ("2026-11-01", "America/New_York"),
    ])
    func clockChangesKeepRealTimeAsleep(day: String, zone: String) throws {
        let zone = try #require(TimeZone(identifier: zone))
        let parts = day.split(separator: "-").compactMap { Int($0) }
        let changed = LocalDay(year: parts[0], month: parts[1], day: parts[2])
        let bedtime = changed.utcMidnight.addingTimeInterval(
            -3_600 - Double(zone.secondsFromGMT(for: at(changed, -12))))
        let nights = SleepNightBuilder(maximumGap: 7_200).nights(
            from: [sleep(.core, from: bedtime, hours: 8)], timeZone: zone)
        #expect(nights.map(\.day) == [changed])
        #expect(nights.map(\.timeAsleep) == [8 * 3_600])
    }
}
