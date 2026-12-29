import BalanceAnalytics
import BalanceDomain
import Foundation
import Observation

public enum TrendPeriod: Int, CaseIterable, Identifiable, Sendable {
    case week = 7
    case month = 30
    case quarter = 90

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        case .quarter: "3 Months"
        }
    }
}

public struct TrendsViewState: Equatable, Sendable {
    public struct Row: Identifiable, Equatable, Sendable {
        public let metric: DailyMetric
        public let title: String
        /// Middle value of the period.
        public let typical: String?
        public let coverage: String
        public let trend: TrendSeries

        public var id: DailyMetric { metric }
    }

    public struct WeeklyLine: Identifiable, Equatable, Sendable {
        public let id: String
        public let title: String
        public let text: String
    }

    public let rows: [Row]
    public let weekly: [WeeklyLine]
    public let isSimulated: Bool
}

/// Loads the longest period once, then switches between periods without reading again.
@MainActor
@Observable
public final class TrendsModel {
    public enum Phase: Equatable, Sendable {
        case loading
        case loaded(TrendsViewState)
        case failed
    }

    public private(set) var phase: Phase = .loading
    public var period: TrendPeriod = .month {
        didSet { if period != oldValue { present() } }
    }

    private struct Summary: Sendable {
        let daily: [DailyMetric: [DailyValue]]
        let weekly: WeeklySummary
        let today: LocalDay
        let isSimulated: Bool
    }

    private let provider: any HealthDataProviding
    private let analyzer: DailyAnalyzer
    private let presenter: TrendsPresenter
    private let timeZone: TimeZone
    private let now: @Sendable () -> Date
    private var summary: Summary?

    public init(
        provider: any HealthDataProviding, analyzer: DailyAnalyzer = DailyAnalyzer(),
        locale: Locale = .autoupdatingCurrent,
        timeZone: TimeZone = .autoupdatingCurrent, now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.analyzer = analyzer
        self.presenter = TrendsPresenter(vocabulary: Vocabulary(locale: locale))
        self.timeZone = timeZone
        self.now = now
    }

    public func load() async {
        do {
            summary = try await Self.read(provider, analyzer: analyzer, now: now(), timeZone: timeZone)
            present()
        } catch {
            // When the screen went away, keep what is already shown.
            if !Task.isCancelled { phase = .failed }
        }
    }

    private func present() {
        guard let summary else { return }
        phase = .loaded(
            presenter.present(
                daily: summary.daily, weekly: summary.weekly, period: period, today: summary.today,
                isSimulated: summary.isSimulated))
    }

    @concurrent
    private static func read(
        _ provider: any HealthDataProviding, analyzer: DailyAnalyzer, now: Date, timeZone: TimeZone
    ) async throws -> Summary {
        // One extra day keeps the oldest night whole.
        let days = Double((TrendPeriod.allCases.map(\.rawValue).max() ?? 0) + 1)
        let history = try await provider.history(
            in: DateInterval(start: now.addingTimeInterval(-days * 86_400), end: now))
        let (daily, nights) = analyzer.summarize(history, timeZone: timeZone)
        let today = LocalDay(containing: now, in: timeZone)
        return Summary(
            daily: daily,
            weekly: WeeklySummaryBuilder().summary(
                daily: daily, nights: nights, today: today, timeZone: timeZone),
            today: today, isSimulated: history.containsSimulatedData)
    }
}

struct TrendsPresenter: Sendable {
    let vocabulary: Vocabulary

    func present(
        daily: [DailyMetric: [DailyValue]], weekly: WeeklySummary, period: TrendPeriod, today: LocalDay,
        isSimulated: Bool
    ) -> TrendsViewState {
        let rows = Vocabulary.order.map { metric in
            let values = (daily[metric] ?? []).filter {
                (0..<period.rawValue).contains(today.days(since: $0.day))
            }
            let sorted = values.map(\.value).sorted()
            let typical = sorted.isEmpty ? nil : (sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2
            return TrendsViewState.Row(
                metric: metric, title: vocabulary.name(of: metric),
                typical: typical.map { vocabulary.format($0, as: metric) },
                coverage: "\(values.count) of \(period.rawValue) days",
                trend: TrendSeries(values: values, usualRange: nil, scale: Vocabulary.chartScale(for: metric)))
        }
        return TrendsViewState(rows: rows, weekly: lines(for: weekly), isSimulated: isSimulated)
    }

    private func lines(for summary: WeeklySummary) -> [TrendsViewState.WeeklyLine] {
        var lines = Vocabulary.order.compactMap { metric in
            summary.changes.first { $0.metric == metric }.map { change in
                let current = vocabulary.format(change.thisWeek, as: metric)
                let previous = vocabulary.format(change.lastWeek, as: metric)
                return TrendsViewState.WeeklyLine(
                    id: metric.rawValue, title: vocabulary.name(of: metric),
                    text: current == previous
                        ? "\(current), the same as last week" : "\(current), last week \(previous)")
            }
        }
        if let variation = summary.bedtimeVariation {
            let minutes = Int((variation / 60).rounded())
            lines.append(
                TrendsViewState.WeeklyLine(
                    id: "bedtime", title: "Bedtime",
                    text: "Typically within \(minutes) minutes of your middle time"))
        }
        return lines
    }
}
