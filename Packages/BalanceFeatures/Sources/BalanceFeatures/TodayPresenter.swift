import BalanceAnalytics
import BalanceDesignSystem
import BalanceDomain
import Foundation

/// Turns an analysis into words. All user-facing health wording lives here so that it can be
/// reviewed and tested in one place.
///
/// Wording rules: describe, never diagnose. "Usual" always means this person's own recent
/// days. No text says that a value is good, bad or healthy.
public struct TodayPresenter: Sendable {
    private let vocabulary: Vocabulary
    private let locale: Locale
    private let timeZone: TimeZone

    public init(locale: Locale = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) {
        vocabulary = Vocabulary(locale: locale)
        self.locale = locale
        self.timeZone = timeZone
    }

    public func present(_ analysis: DailyAnalysis) -> TodayViewState {
        let order = Vocabulary.order
        let assessments = order.compactMap { analysis.comparisons[$0] }
        let (headline, detail) = summary(of: assessments)
        return TodayViewState(
            headline: headline,
            detail: detail,
            rows: order.compactMap { metric in
                analysis.comparisons[metric].map {
                    row(metric, $0, history: analysis.history[metric] ?? [], now: analysis.assessedAt)
                }
            },
            recovery: RecoveryPresenter(vocabulary: vocabulary).present(analysis.recovery),
            stress: StatusRow(
                title: "Stress",
                status: "Not scored",
                explanation: "In a study of 657 people, heart rate variability explained about 1 percent of the "
                    + "differences in how stressed they felt from day to day. That is too little for a fair score.",
                symbol: "flask"),
            isSimulated: analysis.containsSimulatedData)
    }

    /// The part of `state` that widgets show: the headline and overnight HRV.
    func glance(from state: TodayViewState, analysis: DailyAnalysis, maximumAge: TimeInterval) -> GlanceSnapshot {
        let row = state.row(for: .overnightHRV)
        let measuredAt = analysis.comparisons[.overnightHRV]?.reading?.lastMeasured
        return GlanceSnapshot(
            currentUntil: measuredAt?.addingTimeInterval(maximumAge), headline: state.headline,
            value: row?.value, status: row?.status ?? "No data", statusSymbol: row?.statusSymbol ?? "minus",
            tone: row?.tone, band: row?.band, measuredAt: measuredAt, isSimulated: state.isSimulated)
    }

    // MARK: - Summary

    private func summary(of assessments: [Assessment]) -> (headline: String, detail: String) {
        let available = assessments.compactMap { assessment -> (DailyMetric, RangePosition)? in
            guard case .available(let comparison) = assessment.outcome,
                case .comparison(let metric) = assessment.kind
            else { return nil }
            return (metric, comparison.position)
        }
        if available.isEmpty { return emptySummary(of: assessments) }

        let compared = "Compared \(available.count) of \(assessments.count) measurements with your recent days."
        let unusual = available.filter { $0.1 != .withinUsual }
        switch unusual.count {
        case 0:
            return ("In your usual range", compared)
        case 1:
            let (metric, position) = unusual[0]
            let direction = position == .belowUsual ? "below" : "above"
            return ("\(vocabulary.name(of: metric)) \(direction) usual", compared)
        default:
            return ("\(unusual.count) outside your usual range", compared)
        }
    }

    private func emptySummary(of assessments: [Assessment]) -> (headline: String, detail: String) {
        let progress = assessments.compactMap { assessment -> CalibrationProgress? in
            guard case .calibrating(let progress) = assessment.outcome else { return nil }
            return progress
        }
        if let furthest = progress.max(by: { $0.daysCollected < $1.daysCollected }) {
            return (
                "Learning your usual range",
                "\(furthest.daysCollected) of \(furthest.daysRequired) days collected."
            )
        }
        if assessments.contains(where: { if case .staleData = $0.outcome { true } else { false } }) {
            return ("No recent measurements", "The latest readings are more than a day old.")
        }
        return (
            "No measurements yet",
            "Wear your watch overnight. If you already do, check that Balance can read your data in the Health app."
        )
    }

    // MARK: - Rows

    private func row(
        _ metric: DailyMetric, _ assessment: Assessment, history: [DailyValue], now: Date
    ) -> MetricRow {
        let reading = assessment.reading
        let status = describe(assessment.outcome, metric: metric)
        var usualRange: ClosedRange<Double>?
        var band: RangeBandGeometry?
        if case .available(let comparison) = assessment.outcome, let reading {
            let usual = comparison.baseline.usualRange
            let values = history.map(\.value)
            usualRange = usual
            band = RangeBandGeometry(
                value: reading.value, usual: usual,
                extent: (values.min() ?? usual.lowerBound)...(values.max() ?? usual.upperBound))
        }
        return MetricRow(
            metric: metric,
            title: vocabulary.name(of: metric),
            symbol: vocabulary.symbol(for: metric),
            value: reading.map { vocabulary.format($0.value, as: metric) },
            status: status.text,
            statusSymbol: status.symbol,
            tone: status.tone,
            measured: reading.map { measuredText($0.lastMeasured, now: now) },
            band: band,
            explanation: explanation(of: assessment, metric: metric),
            trend: TrendSeries(
                values: history, usualRange: usualRange, scale: Vocabulary.chartScale(for: metric)))
    }

    private func describe(
        _ outcome: AssessmentOutcome, metric: DailyMetric
    ) -> (text: String, symbol: String, tone: Tone?) {
        switch outcome {
        case .available(let comparison):
            switch comparison.position {
            case .belowUsual: ("Below usual", "arrow.down", .notice)
            case .aboveUsual: ("Above usual", "arrow.up", .notice)
            case .withinUsual: ("Usual", "equal", metric == .sleepDuration ? .rest : .calm)
            }
        case .calibrating(let progress):
            ("Learning, \(progress.daysRemaining) more days", "hourglass", nil)
        case .insufficientData: ("No data", "minus", nil)
        case .staleData: ("Not recent", "clock", nil)
        case .unreliableData: ("Unreliable reading", "exclamationmark.triangle", nil)
        case .unavailable: ("Unavailable", "slash.circle", nil)
        }
    }

    private func explanation(of assessment: Assessment, metric: DailyMetric) -> String {
        switch assessment.outcome {
        case .available(let comparison):
            let baseline = comparison.baseline
            let range =
                "\(vocabulary.format(baseline.usualRange.lowerBound, as: metric)) to "
                + vocabulary.format(baseline.usualRange.upperBound, as: metric)
            return "Your usual range is \(range). It covers the middle of \(baseline.coverage.daysWithData) "
                + "recorded days out of the last \(baseline.coverage.windowDays)."
        case .calibrating(let progress):
            return "Balance needs \(progress.daysRequired) recorded days to describe your usual range. "
                + "It has \(progress.daysCollected)."
        case .insufficientData:
            return "Nothing has been recorded, or Balance cannot read it. The Health app does not tell "
                + "Balance which."
        case .staleData:
            return "The last reading is more than a day old, so it is not compared with your usual range."
        case .unreliableData:
            return "The latest reading could not be real and was left out."
        case .unavailable:
            return "This device cannot provide health data."
        }
    }

    private func measuredText(_ date: Date, now: Date) -> String {
        var style = Date.FormatStyle(locale: locale, timeZone: timeZone)
        let measuredDay = LocalDay(containing: date, in: timeZone)
        let isToday = measuredDay == LocalDay(containing: now, in: timeZone)
        style =
            isToday
            ? style.hour().minute()
            : style.month(.abbreviated).day().hour().minute()
        return (isToday ? "Today, " : "") + date.formatted(style)
    }
}
