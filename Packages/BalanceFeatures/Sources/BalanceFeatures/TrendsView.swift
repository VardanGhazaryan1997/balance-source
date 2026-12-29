#if os(iOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    struct TrendsView: View {
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.scenePhase) private var scenePhase
        @Bindable var model: TrendsModel

        var body: some View {
            NavigationStack {
                Group {
                    switch model.phase {
                    case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                    case .loaded(let state): list(state)
                    case .failed:
                        ContentUnavailableView {
                            Label("Couldn’t read health data", systemImage: "heart.slash")
                        } actions: {
                            Button("Try Again") { Task { await model.load() } }
                        }
                    }
                }
                .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
                .navigationTitle("Trends")
                // Three months of data are read only when someone looks at them.
                .task(id: scenePhase) {
                    if scenePhase == .active { await model.load() }
                }
            }
        }

        private func list(_ state: TrendsViewState) -> some View {
            List {
                Section {
                    Picker("Period", selection: $model.period) {
                        ForEach(TrendPeriod.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    if state.isSimulated { SimulatedDataBadge() }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                if !state.weekly.isEmpty {
                    Section("This week") {
                        ForEach(state.weekly) { line in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(line.title).font(.subheadline).foregroundStyle(Surface.secondaryText)
                                Text(line.text)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .listRowBackground(CardBackground())
                }

                ForEach(state.rows) { row in
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(row.title).font(.subheadline).foregroundStyle(Surface.secondaryText)
                            Text(row.typical ?? "No data")
                                .font(.system(.title2, design: .rounded, weight: .semibold))
                            if row.trend.points.count > 1 {
                                TrendChart(
                                    title: row.title, trend: row.trend,
                                    tone: row.metric == .sleepDuration ? .rest : .calm
                                )
                                .frame(height: 160)
                            }
                            Text("Typical value from \(row.coverage)")
                                .font(.caption)
                                .foregroundStyle(Surface.secondaryText)
                        }
                    }
                    .listRowBackground(CardBackground())
                }
            }
            .scrollContentBackground(.hidden)
            .refreshable { await model.load() }
        }
    }
#endif
