import BalanceDomain
import Foundation

/// Tunable rules for the descriptive analytics.
///
/// These are engineering defaults, not findings. SCIENTIFIC_METHODOLOGY.md records why each
/// was chosen and what evidence it still needs.
public struct AnalyticsConfiguration: Hashable, Codable, Sendable {
    /// Trailing days considered for a baseline, excluding the assessed day.
    public var baselineWindowDays: Int
    /// Days with data needed inside the window before a baseline is reported.
    public var minimumBaselineDays: Int
    /// Quantiles bounding the usual range.
    public var lowerQuantile: Double
    public var upperQuantile: Double
    /// Age after which a reading no longer counts as current.
    public var maximumReadingAge: TimeInterval
    /// Longest wakeful gap that still belongs to the same sleep period.
    public var maximumSleepGap: TimeInterval
    /// Shorter sleep is treated as a nap. A nap compared with whole nights would look alarming.
    public var minimumNight: TimeInterval

    public init(
        baselineWindowDays: Int = 28,
        minimumBaselineDays: Int = 14,
        lowerQuantile: Double = 0.1,
        upperQuantile: Double = 0.9,
        maximumReadingAge: TimeInterval = 24 * 3_600,
        maximumSleepGap: TimeInterval = 2 * 3_600,
        minimumNight: TimeInterval = 3 * 3_600
    ) {
        precondition(minimumBaselineDays > 0 && minimumBaselineDays <= baselineWindowDays)
        precondition(lowerQuantile >= 0 && lowerQuantile < upperQuantile && upperQuantile <= 1)
        self.baselineWindowDays = baselineWindowDays
        self.minimumBaselineDays = minimumBaselineDays
        self.lowerQuantile = lowerQuantile
        self.upperQuantile = upperQuantile
        self.maximumReadingAge = maximumReadingAge
        self.maximumSleepGap = maximumSleepGap
        self.minimumNight = minimumNight
    }
}
