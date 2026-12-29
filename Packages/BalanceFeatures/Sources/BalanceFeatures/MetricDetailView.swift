#if canImport(SwiftUI) && canImport(Charts)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    /// One metric in depth: reading, usual range, trend and a plain explanation.
    struct MetricDetailView: View {
        @Environment(\.colorScheme) private var colorScheme
        let row: MetricRow
        let isSimulated: Bool

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.value ?? "No data")
                            .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                        StatusLabel(row: row)
                        if let measured = row.measured {
                            Text(measured).font(.footnote).foregroundStyle(Surface.secondaryText)
                        }
                    }
                    .accessibilityElement(children: .combine)

                    if let band = row.band { RangeBand(band, tone: row.tone ?? .calm) }
                    if row.trend.points.count > 1 {
                        TrendChart(title: row.title, trend: row.trend, tone: row.tone ?? .calm).frame(
                            height: chartHeight)
                    }
                    Text(row.explanation).font(.body)
                    if row.metric == .overnightHRV {
                        Text(
                            "HRV is the variation in time between heartbeats. Apple Watch reports it as SDNN, "
                                + "so it cannot be compared directly with apps that use RMSSD."
                        )
                        .font(.footnote)
                        .foregroundStyle(Surface.secondaryText)
                    }
                    if isSimulated { SimulatedDataBadge() }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            #if os(iOS)
                .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
            #endif
            .navigationTitle(row.title)
        }

        private var chartHeight: CGFloat {
            #if os(watchOS)
                90
            #else
                220
            #endif
        }
    }

    struct StatusLabel: View {
        let row: MetricRow

        var body: some View {
            Label(row.status, systemImage: row.statusSymbol)
                .foregroundStyle(row.tone.map(AnyShapeStyle.init) ?? AnyShapeStyle(Surface.secondaryText))
                .font(.subheadline.weight(.medium))
        }
    }
#endif
