import BalanceDomain
import Foundation

/// Everything the dashboards need, computed from one reading of the health store.
public struct DailyAnalysis: Equatable, Sendable {
    public let assessedAt: Date
    public let comparisons: [DailyMetric: Assessment]
    public let stress: Assessment
    public let recovery: RecoveryTrend
    public let history: [DailyMetric: [DailyValue]]
    public let nights: [SleepNight]
    public let containsSimulatedData: Bool
}

/// Runs the pipeline: normalize, find sleep periods, summarize per day, compare to baseline.
public struct DailyAnalyzer: Sendable {
    public let configuration: AnalyticsConfiguration
    private let makeID: @Sendable () -> UUID

    public init(
        configuration: AnalyticsConfiguration = AnalyticsConfiguration(),
        makeID: @escaping @Sendable () -> UUID = { UUID() }
    ) {
        self.configuration = configuration
        self.makeID = makeID
    }

    /// History needed to assess `now`: the longest window, plus a margin so that the
    /// oldest night is not cut in half.
    public func requiredInterval(endingAt now: Date) -> DateInterval {
        let days = Double(
            max(configuration.baselineWindowDays, RecoveryEngine.recentDays + RecoveryEngine.baselineDays) + 2)
        return DateInterval(start: now.addingTimeInterval(-days * 86_400), end: now)
    }

    /// Daily values and nights without any assessment, for trends over longer periods.
    public func summarize(
        _ history: HealthHistory, timeZone: TimeZone
    ) -> (daily: [DailyMetric: [DailyValue]], nights: [SleepNight]) {
        let stages = prepare(history, timeZone: timeZone)
        return (stages.daily, stages.nights)
    }

    public func analyze(_ history: HealthHistory, now: Date, timeZone: TimeZone) -> DailyAnalysis {
        let (normalized, nights, daily) = prepare(history, timeZone: timeZone)
        let engine = ComparisonEngine(configuration: configuration)

        var comparisons: [DailyMetric: Assessment] = [:]
        for metric in DailyMetric.allCases {
            comparisons[metric] = engine.assess(
                metric, history: daily[metric] ?? [], rejected: normalized.rejected,
                now: now, id: makeID())
        }
        return DailyAnalysis(
            assessedAt: now,
            comparisons: comparisons,
            stress: StressEngine().assess(at: now, id: makeID()),
            recovery: RecoveryEngine().assess(daily: daily, today: LocalDay(containing: now, in: timeZone)),
            history: daily,
            nights: nights,
            containsSimulatedData: history.containsSimulatedData)
    }

    private func prepare(
        _ history: HealthHistory, timeZone: TimeZone
    ) -> (normalized: MeasurementNormalizer.Result, nights: [SleepNight], daily: [DailyMetric: [DailyValue]]) {
        let normalized = MeasurementNormalizer().normalize(history.quantities)
        let nights = SleepNightBuilder(
            maximumGap: configuration.maximumSleepGap, minimumNight: configuration.minimumNight
        )
        .nights(from: history.sleep, timeZone: timeZone)
        let daily = DailyValueExtractor()
            .dailyValues(from: SourceSelector().select(normalized.accepted), nights: nights, timeZone: timeZone)
        return (normalized, nights, daily)
    }
}
