import BalanceDomain
import Foundation

/// The last seven nights next to the four weeks before them.
///
/// Experimental. The comparison follows published practice from endurance training. Combining
/// two signs into one outcome is Balance's own simple rule and has not been validated.
public struct RecoveryTrend: Equatable, Sendable {
    /// One measurement's seven-day average next to its own earlier level.
    public struct Sign: Equatable, Sendable {
        public let metric: DailyMetric
        public let average: Double
        public let usual: ClosedRange<Double>
        public let position: RangePosition

        /// Lower HRV and a higher resting heart rate are the direction seen after hard training,
        /// alcohol and illness. The opposite direction is ambiguous, so it counts as no strain.
        public var suggestsStrain: Bool {
            position == (metric == .overnightHRV ? .belowUsual : .aboveUsual)
        }
    }

    public enum Outcome: Equatable, Sendable {
        /// Neither sign suggests strain.
        case usual
        /// Only one of the two signs suggests strain.
        case mixed
        /// Both signs suggest strain.
        case belowUsual
        case learning(CalibrationProgress)
        case notEnoughRecentNights
    }

    public let outcome: Outcome
    /// Empty unless both measurements could be compared.
    public let signs: [Sign]
    public let algorithmVersion: AlgorithmVersion
}

/// Compares seven-day averages with a personal level. See SCIENTIFIC_METHODOLOGY.md for sources.
public struct RecoveryEngine: Sendable {
    public static let version = AlgorithmVersion(name: "recovery-trend", revision: 1)
    public static let metrics: [DailyMetric] = [.overnightHRV, .restingHeartRate]

    static let recentDays = 7
    static let baselineDays = 28
    static let minimumRecentDays = 4
    static let minimumBaselineDays = 14
    /// Width of the usual band on each side, in standard deviations of single nights.
    static let bandWidth = 0.5
    /// Keeps the band from collapsing when a rounded value hardly ever changes. About 2 percent.
    static let minimumBand = 0.02

    public init() {}

    public func assess(daily: [DailyMetric: [DailyValue]], today: LocalDay) -> RecoveryTrend {
        let windows = Self.metrics.map {
            metric -> (metric: DailyMetric, recent: [Double], earlier: [Double], isCurrent: Bool) in
            let aged = (daily[metric] ?? []).filter { $0.value > 0 }.map { (today.days(since: $0.day), log($0.value)) }
            let recent = aged.filter { (0..<Self.recentDays).contains($0.0) }
            let earlier = aged.filter { (Self.recentDays..<Self.recentDays + Self.baselineDays).contains($0.0) }
            return (metric, recent.map(\.1), earlier.map(\.1), recent.contains { $0.0 <= 1 })
        }
        if windows.contains(where: { $0.earlier.count < Self.minimumBaselineDays }) {
            // Counts the recent week too, because those days become part of the baseline.
            return result(
                .learning(
                    CalibrationProgress(
                        daysCollected: windows.map { $0.recent.count + $0.earlier.count }.min() ?? 0,
                        daysRequired: Self.recentDays + Self.minimumBaselineDays)))
        }
        guard windows.allSatisfy({ $0.isCurrent && $0.recent.count >= Self.minimumRecentDays }) else {
            return result(.notEnoughRecentNights)
        }
        let signs = windows.map { sign($0.metric, recent: $0.recent, earlier: $0.earlier) }
        switch signs.count(where: \.suggestsStrain) {
        case 0: return result(.usual, signs)
        case signs.count: return result(.belowUsual, signs)
        default: return result(.mixed, signs)
        }
    }

    /// Works on logarithms, as the studies do for HRV, because its spread grows with its level.
    private func sign(_ metric: DailyMetric, recent: [Double], earlier: [Double]) -> RecoveryTrend.Sign {
        let average = mean(recent)
        let centre = mean(earlier)
        let variance = earlier.map { ($0 - centre) * ($0 - centre) }.reduce(0, +) / Double(earlier.count - 1)
        let half = max(Self.bandWidth * variance.squareRoot(), Self.minimumBand)
        let position: RangePosition
        // A sign has to hold without its most extreme night, so one odd night is not a trend.
        if withoutOne(recent, dropping: recent.min()) < centre - half {
            position = .belowUsual
        } else if withoutOne(recent, dropping: recent.max()) > centre + half {
            position = .aboveUsual
        } else {
            position = .withinUsual
        }
        return RecoveryTrend.Sign(
            metric: metric, average: exp(average), usual: exp(centre - half)...exp(centre + half),
            position: position)
    }

    private func withoutOne(_ values: [Double], dropping dropped: Double?) -> Double {
        (values.reduce(0, +) - (dropped ?? 0)) / Double(values.count - 1)
    }

    private func mean(_ values: [Double]) -> Double { values.reduce(0, +) / Double(values.count) }

    private func result(_ outcome: RecoveryTrend.Outcome, _ signs: [RecoveryTrend.Sign] = []) -> RecoveryTrend {
        RecoveryTrend(outcome: outcome, signs: signs, algorithmVersion: Self.version)
    }
}
