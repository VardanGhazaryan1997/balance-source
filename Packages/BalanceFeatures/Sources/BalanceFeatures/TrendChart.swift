#if canImport(SwiftUI) && canImport(Charts)
    import BalanceDesignSystem
    import Charts
    import SwiftUI

    /// Daily values over the usual range. Missing days appear as gaps.
    struct TrendChart: View {
        let title: String
        let trend: TrendSeries
        let tone: Tone

        var body: some View {
            Chart {
                if let usual = trend.usualRange, let first = trend.points.first,
                    let last = trend.points.last
                {
                    RectangleMark(
                        xStart: .value("First day", first.day.utcMidnight),
                        xEnd: .value("Last day", last.day.utcMidnight),
                        yStart: .value("Usual range, low", usual.lowerBound),
                        yEnd: .value("Usual range, high", usual.upperBound)
                    )
                    .foregroundStyle(tone.opacity(0.15))
                    .accessibilityHidden(true)
                }
                ForEach(trend.points) { point in
                    LineMark(
                        x: .value("Day", point.day.utcMidnight),
                        y: .value(title, point.value),
                        series: .value("Segment", point.segment)
                    )
                    .interpolationMethod(.monotone)
                    .foregroundStyle(tone)
                    PointMark(
                        x: .value("Day", point.day.utcMidnight),
                        y: .value(title, point.value)
                    )
                    .symbolSize(14)
                    .foregroundStyle(tone)
                }
            }
            .chartYScale(domain: .automatic(includesZero: false))
            // Days are plotted at midnight UTC, so the axis has to be read in UTC as well.
            .environment(\.timeZone, .gmt)
            .accessibilityLabel("\(title), daily values")
        }
    }
#endif
