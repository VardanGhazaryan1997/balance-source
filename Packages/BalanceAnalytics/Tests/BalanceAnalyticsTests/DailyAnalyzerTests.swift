import BalanceDomain
import BalanceMockData
import Foundation
import Testing

@testable import BalanceAnalytics

private let now = at(today, 10)

private func analyze(_ history: HealthHistory, now: Date = now) -> DailyAnalysis {
    let fixedID = UUID()
    return DailyAnalyzer(makeID: { fixedID }).analyze(history, now: now, timeZone: .gmt)
}

private func analyze(_ scenario: MockScenario) -> DailyAnalysis {
    analyze(SimulatedHistory(scenario: scenario, now: now, timeZone: .gmt).generate())
}

@Suite struct AssessmentStateTests {
    private let month = Dictionary(uniqueKeysWithValues: (1...20).map { ($0, 58 + Double($0 % 5)) })

    private func restingOutcome(_ samples: [QuantityMeasurement]) -> AssessmentOutcome? {
        analyze(HealthHistory(quantities: samples)).comparisons[.restingHeartRate]?.outcome
    }

    @Test(arguments: [(50.0, RangePosition.belowUsual), (60, .withinUsual), (75, .aboveUsual)])
    func comparesWithOwnRange(value: Double, expected: RangePosition) throws {
        let outcome = restingOutcome(restingHeartRates(month.merging([0: value]) { $1 }))
        guard case .available(let comparison) = outcome else {
            Issue.record("Unexpected outcome \(String(describing: outcome))")
            return
        }
        #expect(comparison.position == expected)
    }

    @Test func neverPresentsOldDataAsCurrent() {
        let lastMeasured = at(today.adding(days: -2), 7)
        let samples = restingHeartRates(month.filter { $0.key >= 2 })
        #expect(restingOutcome(samples) == .staleData(lastMeasured: lastMeasured))
    }

    @Test func flagsCorruptReadingAsUnreliable() {
        #expect(
            restingOutcome(restingHeartRates(month.filter { $0.key >= 2 }.merging([0: 9_999]) { $1 }))
                == .unreliableData)
    }

    @Test func ignoresSamplesDatedInTheFuture() {
        let samples = restingHeartRates(month) + [sample(.restingHeartRate, 90, at: at(today, 20))]
        let assessment = analyze(HealthHistory(quantities: samples), now: at(today, 6))
            .comparisons[.restingHeartRate]
        #expect(assessment?.reading?.day == today.adding(days: -1))
    }

    @Test func reportsNoDataWithoutGuessingWhy() {
        let analysis = analyze(.noData)
        #expect(analysis.comparisons.values.allSatisfy { $0.outcome == .insufficientData })
        #expect(!analysis.containsSimulatedData)
    }

    @Test func latestRestingHeartRateOfTheDayWins() {
        let samples = [
            sample(.restingHeartRate, 64, at: at(today, 7)), sample(.restingHeartRate, 59, at: at(today, 9)),
        ]
        let reading = analyze(HealthHistory(quantities: samples)).comparisons[.restingHeartRate]?.reading
        #expect(reading?.value == 59)
    }
}

@Suite struct PipelineTests {
    @Test func steadyMonthIsWithinRange() {
        for (metric, assessment) in analyze(.steadyMonth).comparisons {
            guard case .available(let comparison) = assessment.outcome else {
                Issue.record("\(metric) was \(assessment.outcome)")
                continue
            }
            #expect(comparison.position == .withinUsual, "\(metric)")
            #expect(!assessment.sourceMeasurementDates.isEmpty)
            #expect(assessment.baselineVersion == BaselineEngine.version)
        }
    }

    @Test func unusualNightMovesHRVDownAndHeartRateUp() {
        func position(_ metric: DailyMetric) -> RangePosition? {
            guard case .available(let result) = analyze(.unusualNight).comparisons[metric]?.outcome
            else { return nil }
            return result.position
        }
        #expect(position(.overnightHRV) == .belowUsual)
        #expect(position(.restingHeartRate) == .aboveUsual)
    }

    @Test func newUserIsCalibrating() {
        #expect(
            analyze(.newUser).comparisons[.overnightHRV]?.outcome
                == .calibrating(CalibrationProgress(daysCollected: 5, daysRequired: 14)))
    }

    @Test func missingNightsLeaveGapsInsteadOfFilledValues() {
        let days = Set(analyze(.missingNights).history[.overnightHRV, default: []].map(\.day))
        #expect(!days.contains(today.adding(days: -3)))
        #expect(days.contains(today.adding(days: -2)))
    }

    @Test func daytimeHRVStaysOutOfOvernightValues() {
        let night = [sleep(.core, from: at(today, 0), hours: 6)]
        let samples = [
            sample(.heartRateVariabilitySDNN, 50, at: at(today, 2), lasting: 60),
            sample(.heartRateVariabilitySDNN, 20, at: at(today, 9), lasting: 60),
        ]
        let reading = analyze(HealthHistory(quantities: samples, sleep: night))
            .comparisons[.overnightHRV]?.reading
        #expect(reading?.value == 50)
        #expect(reading?.measurementDates.count == 1)
    }

    @Test(arguments: MockScenario.allCases)
    func stressIsNeverEstimated(scenario: MockScenario) {
        #expect(analyze(scenario).stress.outcome == .unavailable(.methodNotValidated))
    }

    @Test func sameInputGivesSameResult() {
        let history = SimulatedHistory(scenario: .missingNights, now: now, timeZone: .gmt).generate()
        let shuffled = HealthHistory(
            quantities: history.quantities.shuffled(), sleep: history.sleep.shuffled())
        let analyzer = DailyAnalyzer(makeID: { UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) })
        #expect(
            analyzer.analyze(history, now: now, timeZone: .gmt)
                == analyzer.analyze(shuffled, now: now, timeZone: .gmt))
    }

    @Test func daylightSavingNightCountsElapsedTime() throws {
        // Clocks in New York go forward at 02:00 on 8 March 2026: 23:00 to 07:00 is 7 hours.
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let start = Date(timeIntervalSince1970: 1_772_942_400)  // 7 March 23:00 EST
        let segment = sleep(.core, from: start, hours: 7, zone: zone.identifier)
        let night = try #require(
            SleepNightBuilder(maximumGap: 0).nights(from: [segment], timeZone: .gmt).first)
        #expect(night.day == LocalDay(year: 2026, month: 3, day: 8))
        #expect(night.timeAsleep == 7 * 3_600)
    }
}
