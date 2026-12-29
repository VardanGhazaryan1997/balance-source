import BalanceDomain
import Foundation

/// Describes a person's usual range from their own recent days.
///
/// The range is a pair of quantiles, so it assumes no distribution, applies no weights and
/// is barely moved by a few extreme days. It adapts gradually as the window slides.
public struct BaselineEngine: Sendable {
    public static let version = AlgorithmVersion(name: "quantile-baseline", revision: 1)

    private let configuration: AnalyticsConfiguration

    public init(configuration: AnalyticsConfiguration) {
        self.configuration = configuration
    }

    /// The baseline against which `day` should be judged. Values from `day` itself are
    /// excluded, so a reading never influences its own yardstick.
    public func baseline(
        for metric: DailyMetric, from history: [DailyValue], before day: LocalDay
    ) -> BaselineStatus {
        let window = history.filter { value in
            let age = day.days(since: value.day)
            return value.metric == metric && age >= 1 && age <= configuration.baselineWindowDays
        }
        let values = window.map(\.value)
        guard window.count >= configuration.minimumBaselineDays,
            let median = Statistics.quantile(0.5, of: values),
            let lower = Statistics.quantile(configuration.lowerQuantile, of: values),
            let upper = Statistics.quantile(configuration.upperQuantile, of: values),
            let firstDay = window.map(\.day).min(),
            let lastDay = window.map(\.day).max()
        else {
            return .calibrating(
                CalibrationProgress(
                    daysCollected: window.count, daysRequired: configuration.minimumBaselineDays))
        }
        return .ready(
            PersonalBaseline(
                metric: metric, median: median, usualRange: lower...upper,
                coverage: DataCoverage(
                    daysWithData: window.count, windowDays: configuration.baselineWindowDays),
                firstDay: firstDay, lastDay: lastDay, version: Self.version))
    }
}
