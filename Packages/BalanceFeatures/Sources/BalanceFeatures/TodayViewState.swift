import BalanceDesignSystem
import BalanceDomain
import Foundation

/// Display-ready content for the Today screens on both devices.
public struct TodayViewState: Equatable, Sendable {
    public let headline: String
    public let detail: String
    public let rows: [MetricRow]
    public let recovery: RecoveryViewState
    public let stress: StatusRow
    public let isSimulated: Bool

    public func row(for metric: DailyMetric) -> MetricRow? {
        rows.first { $0.metric == metric }
    }
}

/// The experimental recovery trend. It has words and ranges, but no score.
public struct RecoveryViewState: Equatable, Sendable {
    public struct Sign: Identifiable, Equatable, Sendable {
        public let metric: DailyMetric
        public let title: String
        public let average: String
        public let usual: String
        public let status: String
        public let statusSymbol: String
        public let tone: Tone?
        public let band: RangeBandGeometry

        public var id: DailyMetric { metric }
    }

    public let status: String
    public let statusSymbol: String
    public let tone: Tone?
    public let explanation: String
    public let signs: [Sign]
}

public struct StatusRow: Equatable, Sendable {
    public let title: String
    public let status: String
    public let explanation: String
    public let symbol: String
}

public struct MetricRow: Identifiable, Equatable, Sendable {
    public let metric: DailyMetric
    public let title: String
    public let symbol: String
    /// `nil` when nothing was ever recorded.
    public let value: String?
    public let status: String
    /// Repeats the status as a shape, so it never depends on color alone.
    public let statusSymbol: String
    public let tone: Tone?
    /// When the reading was taken.
    public let measured: String?
    public let band: RangeBandGeometry?
    public let explanation: String
    public let trend: TrendSeries

    public var id: DailyMetric { metric }

    public var accessibilityLabel: String {
        [title, value, status, measured].compactMap(\.self).joined(separator: ", ")
    }
}

/// Points for a trend chart, broken wherever a day is missing.
public struct TrendSeries: Equatable, Sendable {
    public struct Point: Identifiable, Equatable, Sendable {
        public let day: LocalDay
        public let value: Double
        /// Points on either side of a gap differ here, so a chart never joins them.
        public let segment: Int

        public var id: LocalDay { day }
    }

    public let points: [Point]
    public let usualRange: ClosedRange<Double>?

    /// - Parameter scale: Multiplier into display units, for example seconds to hours.
    public init(values: [DailyValue], usualRange: ClosedRange<Double>?, scale: Double) {
        var points: [Point] = []
        var segment = 0
        for value in values.sorted(by: { $0.day < $1.day }) {
            if let previous = points.last, value.day.days(since: previous.day) > 1 { segment += 1 }
            points.append(Point(day: value.day, value: value.value * scale, segment: segment))
        }
        self.points = points
        self.usualRange = usualRange.map { $0.lowerBound * scale...$0.upperBound * scale }
    }
}
