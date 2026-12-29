import BalanceDomain
import Foundation
import Testing

@testable import BalanceAnalytics

@Suite struct StatisticsTests {
    @Test func quantilesMatchHandCalculatedType7Values() {
        let values: [Double] = [4, 1, 3, 2]
        #expect(Statistics.quantile(0, of: values) == 1)
        #expect(Statistics.quantile(0.5, of: values) == 2.5)
        #expect(Statistics.quantile(0.25, of: values) == 1.75)
        #expect(Statistics.quantile(1, of: values) == 4)
        #expect(Statistics.quantile(0.5, of: []) == nil)
    }
}

@Suite struct BaselineEngineTests {
    private let engine = BaselineEngine(configuration: AnalyticsConfiguration())

    private func values(_ valuesByAge: [Int: Double]) -> [DailyValue] {
        valuesByAge.map { age, value in
            let day = today.adding(days: -age)
            return DailyValue(
                metric: .restingHeartRate, day: day, value: value, measurementDates: [at(day, 7)],
                provenance: .simulated)
        }
    }

    private func ready(_ history: [DailyValue]) throws -> PersonalBaseline {
        let status = engine.baseline(for: .restingHeartRate, from: history, before: today)
        guard case .ready(let baseline) = status else {
            Issue.record("Expected a baseline, got \(status)")
            throw CancellationError()
        }
        return baseline
    }

    @Test func calibratesUntilEnoughDays() throws {
        let thirteen = values(Dictionary(uniqueKeysWithValues: (1...13).map { ($0, 60) }))
        #expect(
            engine.baseline(for: .restingHeartRate, from: thirteen, before: today)
                == .calibrating(CalibrationProgress(daysCollected: 13, daysRequired: 14)))
        #expect(try ready(thirteen + values([14: 60])).coverage.daysWithData == 14)
    }

    @Test func ignoresTheAssessedDayAndDaysOutsideTheWindow() throws {
        let window = values(Dictionary(uniqueKeysWithValues: (1...28).map { ($0, 60) }))
        let baseline = try ready(window + values([0: 200, 29: 200]))
        #expect(baseline.usualRange == 60...60)
        #expect(baseline.lastDay == today.adding(days: -1))
        #expect(baseline.firstDay == today.adding(days: -28))
    }

    @Test func toleratesGapsAndOutliers() throws {
        // 20 of 28 days, two of them wildly off.
        var history = Dictionary(uniqueKeysWithValues: (1...20).map { ($0, 58 + Double($0 % 5)) })
        let clean = try ready(values(history))
        history[3] = 180
        history[11] = 25
        let disturbed = try ready(values(history))
        #expect(abs(disturbed.median - clean.median) <= 1)
        #expect(disturbed.usualRange.upperBound < 70)
        #expect(disturbed.usualRange.lowerBound > 50)
    }
}
