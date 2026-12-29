#if os(iOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    /// The iPhone dashboard.
    struct TodayView: View {
        @State private var isCheckingIn = false
        let model: AppModel

        var body: some View {
            NavigationStack {
                Group {
                    switch model.today.phase {
                    case .loading: ProgressView()
                    case .loaded(let state): TodayList(state: state)
                    case .failed:
                        ContentUnavailableView {
                            Label("Couldn’t read health data", systemImage: "heart.slash")
                        } actions: {
                            Button("Try Again") { Task { await model.today.load() } }
                        }
                    }
                }
                .navigationTitle("Today")
                .toolbar {
                    Button("Check In", systemImage: "plus") { isCheckingIn = true }
                        .accessibilityIdentifier("check-in")
                }
            }
            .refreshable { await model.today.load() }
            .sheet(isPresented: $isCheckingIn) {
                NavigationStack { CheckInView(model: model) }
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private struct TodayList: View {
        @Environment(\.colorScheme) private var colorScheme
        let state: TodayViewState

        var body: some View {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(state.headline)
                            .font(.system(.title, design: .rounded, weight: .semibold))
                            .accessibilityIdentifier("headline")
                        Text(state.detail).font(.subheadline).foregroundStyle(Surface.secondaryText)
                        if state.isSimulated { SimulatedDataBadge() }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section {
                    ForEach(state.rows) { row in
                        NavigationLink {
                            MetricDetailView(row: row, isSimulated: state.isSimulated)
                        } label: {
                            MetricRowView(row: row)
                        }
                        .accessibilityIdentifier("metric-\(row.metric.rawValue)")
                    }
                }
                .listRowBackground(CardBackground())
                Section {
                    NavigationLink {
                        RecoveryView(recovery: state.recovery, isSimulated: state.isSimulated)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Recovery").font(.subheadline).foregroundStyle(Surface.secondaryText)
                                Spacer()
                                ExperimentalBadge()
                            }
                            Label(state.recovery.status, systemImage: state.recovery.statusSymbol)
                                .font(.system(.title3, design: .rounded, weight: .semibold))
                                .foregroundStyle(
                                    state.recovery.tone.map(AnyShapeStyle.init) ?? AnyShapeStyle(Surface.secondaryText))
                            Text(state.recovery.explanation).font(.footnote).foregroundStyle(Surface.secondaryText)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    .accessibilityIdentifier("recovery")
                }
                .listRowBackground(CardBackground())
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        LabeledContent {
                            Text(state.stress.status)
                        } label: {
                            Label(state.stress.title, systemImage: state.stress.symbol)
                        }
                        Text(state.stress.explanation).font(.footnote).foregroundStyle(Surface.secondaryText)
                    }
                    .accessibilityElement(children: .combine)
                } footer: {
                    Text("Balance describes wellness patterns. It does not diagnose or treat any condition.")
                        .foregroundStyle(Surface.secondaryText)
                }
                .listRowBackground(CardBackground())
            }
            .scrollContentBackground(.hidden)
            .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
        }
    }

    private struct MetricRowView: View {
        let row: MetricRow

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                Label(row.title, systemImage: row.symbol)
                    .font(.subheadline)
                    .foregroundStyle(Surface.secondaryText)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        value
                        Spacer()
                        StatusLabel(row: row)
                    }
                    VStack(alignment: .leading) {
                        value
                        StatusLabel(row: row)
                    }
                }
                if let band = row.band { RangeBand(band, tone: row.tone ?? .calm) }
                if let measured = row.measured {
                    Text(measured).font(.caption).foregroundStyle(Surface.secondaryText)
                }
            }
            .padding(.vertical, 6)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.accessibilityLabel)
        }

        private var value: some View {
            Text(row.value ?? "–")
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
    }
#endif
