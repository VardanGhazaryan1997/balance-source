import BalanceDomain
import Foundation
import Testing

@testable import BalanceAnalytics

@Suite struct SourceSelectorTests {
    private let selector = SourceSelector()

    private func days(_ ages: ClosedRange<Int>, _ value: Double, from source: MeasurementSource)
        -> [QuantityMeasurement]
    {
        ages.map { sample(.restingHeartRate, value, at: at(today.adding(days: -$0), 7), source: source) }
    }

    @Test func keepsTheSourceWithMoreDays() {
        let kept = selector.select(days(0...20, 60, from: watch) + days(0...5, 50, from: ring))
        #expect(kept.count == 21)
        #expect(kept.allSatisfy { $0.source == watch })
    }

    @Test func leavesARetiredDeviceBehind() {
        let kept = selector.select(days(10...40, 60, from: watch) + days(0...5, 50, from: ring))
        #expect(kept.count == 6)
        #expect(kept.allSatisfy { $0.source == ring })
    }

    @Test func aNewAppleWatchContinuesTheRecord() {
        let old = MeasurementSource(name: "Old", bundleIdentifier: "com.apple.health.AAAA")
        let new = MeasurementSource(name: "New", bundleIdentifier: "com.apple.health.BBBB")
        #expect(selector.select(days(10...30, 60, from: old) + days(0...9, 61, from: new)).count == 31)
    }

    @Test func choosesPerMetricAndIgnoresOrder() {
        let heart = days(0...20, 60, from: watch) + days(0...5, 50, from: ring)
        let breathing = [sample(.respiratoryRate, 14, at: at(today, 2), source: ring)]
        let kept = selector.select(heart + breathing)
        #expect(kept.contains { $0.metric == .respiratoryRate })
        #expect(Set(kept.map(\.id)) == Set(selector.select((breathing + heart).reversed()).map(\.id)))
    }

    @Test func dailyValuesComeFromOneSource() {
        let history = HealthHistory(
            quantities: days(0...20, 60, from: watch) + days(0...20, 90, from: ring).dropLast(3))
        let values = DailyAnalyzer().analyze(history, now: at(today, 12), timeZone: .gmt).history[.restingHeartRate]
        #expect(values?.allSatisfy { $0.value == 60 } == true)
        #expect(values?.count == 21)
    }
}
