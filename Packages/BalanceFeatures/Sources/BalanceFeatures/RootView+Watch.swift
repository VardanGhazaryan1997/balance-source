#if os(watchOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    /// The Apple Watch dashboard. The first page answers the main question at a glance, and
    /// the Digital Crown moves on to one page per measurement.
    public struct RootView: View {
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.isLuminanceReduced) private var isLuminanceReduced
        @Bindable private var model: AppModel

        public init(model: AppModel) {
            self.model = model
        }

        public var body: some View {
            NavigationStack {
                switch (model.access, model.today.phase) {
                case (.needsPermission, _): PermissionView(model: model)
                case (.checking, _), (.ready, .loading): ProgressView()
                case (.ready, .loaded(let state)): pages(for: state)
                case (.ready, .failed):
                    ContentUnavailableView("Couldn’t read health data", systemImage: "heart.slash")
                }
            }
            .task(id: scenePhase) {
                if scenePhase == .active { await model.refresh() }
            }
            .tint(Tone.calm)
            .alert("Entries won’t be kept", isPresented: $model.storageIsTemporary) {
            } message: {
                Text("Balance can’t open its storage. New entries are lost when the app closes. Restarting may help.")
            }
            .alert("Couldn’t save", isPresented: $model.saveFailed) {
            } message: {
                Text("Please try again.")
            }
        }

        /// Black while the wrist is down, which is darker and saves power.
        private var background: AnyShapeStyle {
            isLuminanceReduced ? AnyShapeStyle(.black) : AnyShapeStyle(Aurora.watchGradient)
        }

        private func pages(for state: TodayViewState) -> some View {
            TabView {
                OverviewPage(state: state)
                    .containerBackground(background, for: .tabView)
                RecoveryView(recovery: state.recovery, isSimulated: state.isSimulated)
                    .containerBackground(background, for: .tabView)
                ForEach(state.rows) { row in
                    MetricDetailView(row: row, isSimulated: state.isSimulated)
                        .containerBackground(background, for: .tabView)
                }
                ActionsPage(model: model)
                    .containerBackground(background, for: .tabView)
            }
            .tabViewStyle(.verticalPage)
        }
    }

    private struct OverviewPage: View {
        @Environment(\.isLuminanceReduced) private var isLuminanceReduced
        let state: TodayViewState

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                Text(state.headline)
                    .font(.system(.headline, design: .rounded))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                if let hrv = state.row(for: .overnightHRV) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(hrv.value ?? "–")
                            .font(.system(.title2, design: .rounded, weight: .semibold))
                        Spacer(minLength: 4)
                        StatusLabel(row: hrv).labelStyle(.iconOnly)
                    }
                    if let band = hrv.band { RangeBand(band, tone: hrv.tone ?? .calm, height: 6) }
                    Text([hrv.title, hrv.measured].compactMap(\.self).joined(separator: " · "))
                        .font(.caption2)
                        .foregroundStyle(Surface.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                HStack {
                    compact(state.row(for: .restingHeartRate))
                    Spacer(minLength: 4)
                    compact(state.row(for: .sleepDuration))
                }
                Label("Recovery: \(state.recovery.status)", systemImage: "flask")
                    .font(.caption2)
                    .foregroundStyle(Surface.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if state.isSimulated { SimulatedDataBadge() }
            }
            .padding(.horizontal, 4)
            .opacity(isLuminanceReduced ? 0.7 : 1)
            .navigationTitle("Today")
        }

        @ViewBuilder
        private func compact(_ row: MetricRow?) -> some View {
            if let row {
                Label(row.value ?? "–", systemImage: row.symbol)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel(row.accessibilityLabel)
            }
        }
    }

    private struct ActionsPage: View {
        let model: AppModel

        var body: some View {
            VStack(spacing: 10) {
                NavigationLink {
                    BreathingView(model: model)
                } label: {
                    Label("Breathe", systemImage: "wind").frame(maxWidth: .infinity, alignment: .leading)
                }
                NavigationLink {
                    CheckInView(model: model)
                } label: {
                    Label("Check In", systemImage: "plus.circle").frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle("Take a moment")
        }
    }
#endif
