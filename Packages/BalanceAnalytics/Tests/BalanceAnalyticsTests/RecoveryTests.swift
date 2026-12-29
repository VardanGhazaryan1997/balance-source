import BalanceDomain
import BalanceMockData
import Foundation
import Testing

@testable import BalanceAnalytics

@Suite struct RecoveryTests {
    /// Values by age in days. HRV and resting heart rate get the same days.
    private func assess(days: some Sequence<Int>, hrv: (Int) -> Double, heartRate: (Int) -> Double) -> RecoveryTrend {
        func values(_ metric: DailyMetric, _ value: (Int) -> Double) -> [DailyValue] {
            days.map { age in
                let day = today.adding(days: -age)
                return DailyValue(
                    metric: metric, day: day, value: value(age), measurementDates: [at(day, 7)],
                    provenance: .simulated)
            }
        }
        return RecoveryEngine().assess(
            daily: [
                .overnightHRV: values(.overnightHRV, hrv), .restingHeartRate: values(.restingHeartRate, heartRate),
            ],
            today: today)
    }

    /// Alternates around `centre`, so that the spread is known.
    private func wobble(_ centre: Double, _ age: Int) -> Double { centre * (age.isMultiple(of: 2) ? 1.1 : 1 / 1.1) }

    @Test func calculatesTheBandFromEarlierNightsOnly() throws {
        let trend = assess(days: 0..<35, hrv: { $0 < 7 ? 40 : wobble(50, $0) }, heartRate: { wobble(60, $0) })
        let sign = try #require(trend.signs.first)
        // Logarithms alternate by ln 1.1. With 28 nights the sample deviation is ln 1.1 times sqrt(28/27).
        let half = 0.5 * log(1.1) * (28.0 / 27).squareRoot()
        #expect(abs(sign.average - 40) < 1e-9)
        #expect(abs(sign.usual.lowerBound - 50 * exp(-half)) < 1e-9)
        #expect(abs(sign.usual.upperBound - 50 * exp(half)) < 1e-9)
        #expect(sign.position == .belowUsual)
        #expect(trend.outcome == .mixed)
    }

    @Test func needsBothSignsInTheStrainDirection() {
        func outcome(hrv: Double, heartRate: Double) -> RecoveryTrend.Outcome {
            assess(
                days: 0..<35, hrv: { $0 < 7 ? hrv : wobble(50, $0) }, heartRate: { $0 < 7 ? heartRate : wobble(60, $0) }
            ).outcome
        }
        #expect(outcome(hrv: 50, heartRate: 60) == .usual)
        #expect(outcome(hrv: 40, heartRate: 70) == .belowUsual)
        #expect(outcome(hrv: 50, heartRate: 70) == .mixed)
        // Higher HRV with a lower heart rate is never presented as strain.
        #expect(outcome(hrv: 60, heartRate: 50) == .usual)
    }

    @Test func oneBadNightIsNotATrend() {
        // Far enough out to pull a plain seven-day average below the band.
        let trend = assess(days: 0..<35, hrv: { $0 == 0 ? 25 : 50 }, heartRate: { $0 == 0 ? 80 : 60 })
        #expect(trend.outcome == .usual)
    }

    @Test func constantValuesDoNotRaiseTinyChanges() {
        let trend = assess(days: 0..<35, hrv: { $0 < 7 ? 49.5 : 50 }, heartRate: { $0 < 7 ? 60.5 : 60 })
        #expect(trend.outcome == .usual)
    }

    @Test func waitsForEnoughNights() {
        #expect(
            assess(days: 0..<20, hrv: { _ in 50 }, heartRate: { _ in 60 }).outcome
                == .learning(CalibrationProgress(daysCollected: 20, daysRequired: 21)))
        #expect(
            assess(days: 3..<35, hrv: { _ in 50 }, heartRate: { _ in 60 }).outcome == .notEnoughRecentNights)
        #expect(
            assess(days: [0, 1, 2] + Array(7..<35), hrv: { _ in 50 }, heartRate: { _ in 60 }).outcome
                == .notEnoughRecentNights)
    }

    @Test(arguments: [
        (MockScenario.steadyMonth, RecoveryTrend.Outcome.usual), (.unusualNight, .usual), (.demandingWeek, .belowUsual),
    ])
    func scenariosShowWhatTheirNamesSay(scenario: MockScenario, expected: RecoveryTrend.Outcome) {
        let now = at(today, 10)
        let history = SimulatedHistory(scenario: scenario, now: now, timeZone: .gmt).generate()
        #expect(DailyAnalyzer().analyze(history, now: now, timeZone: .gmt).recovery.outcome == expected)
    }
}
