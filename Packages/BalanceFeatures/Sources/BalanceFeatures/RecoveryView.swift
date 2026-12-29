#if os(iOS) || os(watchOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    /// The experimental recovery trend: its two signs, and how to read them.
    struct RecoveryView: View {
        @Environment(\.colorScheme) private var colorScheme
        let recovery: RecoveryViewState
        let isSimulated: Bool

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        ExperimentalBadge()
                        Text(recovery.status)
                            .font(.system(.title, design: .rounded, weight: .semibold))
                        Text(recovery.explanation).font(.subheadline)
                    }
                    ForEach(recovery.signs) { RecoverySignView(sign: $0) }
                    ForEach(RecoveryPresenter.method, id: \.self) {
                        Text($0).font(.footnote).foregroundStyle(Surface.secondaryText)
                    }
                    if isSimulated { SimulatedDataBadge() }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            #if os(iOS)
                .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
            #endif
            .navigationTitle("Recovery")
        }
    }

    private struct RecoverySignView: View {
        let sign: RecoveryViewState.Sign

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(sign.title), 7-day average").font(.subheadline).foregroundStyle(Surface.secondaryText)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        average
                        Spacer()
                        status
                    }
                    VStack(alignment: .leading) {
                        average
                        status
                    }
                }
                RangeBand(sign.band, tone: sign.tone ?? .calm)
                Text("Previous four weeks: \(sign.usual)").font(.caption).foregroundStyle(Surface.secondaryText)
            }
            #if os(iOS)
                .padding()
                .background(Surface.card, in: .rect(cornerRadius: 26))
            #endif
            .accessibilityElement(children: .combine)
        }

        private var average: some View {
            Text(sign.average).font(.system(.title2, design: .rounded, weight: .semibold))
        }

        private var status: some View {
            Label(sign.status, systemImage: sign.statusSymbol)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(sign.tone ?? .calm)
        }
    }

    struct ExperimentalBadge: View {
        var body: some View {
            Label("Experimental", systemImage: "flask")
                .font(.caption.weight(.medium))
                .foregroundStyle(Surface.secondaryText)
        }
    }
#endif
