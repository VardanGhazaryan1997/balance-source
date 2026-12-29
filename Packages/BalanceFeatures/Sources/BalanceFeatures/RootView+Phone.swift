#if os(iOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    /// The iPhone app.
    public struct RootView: View {
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.colorScheme) private var colorScheme
        @Bindable private var model: AppModel

        public init(model: AppModel) {
            self.model = model
        }

        public var body: some View {
            Group {
                switch model.access {
                case .checking: ProgressView()
                case .needsPermission:
                    PermissionView(model: model)
                        .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
                case .ready: tabs
                }
            }
            .tint(Tone.calm)
            .task(id: scenePhase) {
                if scenePhase == .active { await model.refresh() }
            }
            .alert("Entries won’t be kept", isPresented: $model.storageIsTemporary) {
            } message: {
                Text("Balance can’t open its storage. New entries are lost when the app closes. Restarting may help.")
            }
            .alert("Couldn’t save", isPresented: $model.saveFailed) {
            } message: {
                Text("Your entry was not saved. Please try again.")
            }
        }

        private var tabs: some View {
            TabView {
                Tab("Today", systemImage: "sun.horizon") { TodayView(model: model) }
                Tab("Trends", systemImage: "chart.xyaxis.line") { TrendsView(model: model.trends) }
                Tab("Breathe", systemImage: "wind") { BreatheTab(model: model) }
                Tab("Settings", systemImage: "gearshape") { SettingsView(model: model) }
            }
        }
    }

    private struct BreatheTab: View {
        @Environment(\.colorScheme) private var colorScheme
        let model: AppModel

        var body: some View {
            NavigationStack {
                BreathingView(model: model)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
                    .toolbar {
                        NavigationLink {
                            JournalView(model: model)
                        } label: {
                            Label("History", systemImage: "clock.arrow.circlepath")
                        }
                    }
            }
        }
    }

    /// Past check-ins and breathing sessions. Swipe to delete.
    struct JournalView: View {
        @Environment(\.colorScheme) private var colorScheme
        let model: AppModel

        var body: some View {
            List {
                Section("Check-ins") {
                    ForEach(model.records.checkIns) { checkIn in
                        LabeledContent {
                            Text(checkIn.date, format: .dateTime.month().day().hour().minute())
                        } label: {
                            Label(checkIn.feeling.title, systemImage: checkIn.feeling.symbol)
                        }
                    }
                    .onDelete { delete($0.map { model.records.checkIns[$0].id }) }
                }
                Section("Breathing") {
                    ForEach(model.records.sessions) { session in
                        LabeledContent {
                            Text(session.start, format: .dateTime.month().day().hour().minute())
                        } label: {
                            Text(Duration.seconds(session.duration), format: .time(pattern: .minuteSecond))
                        }
                    }
                    .onDelete { delete($0.map { model.records.sessions[$0].id }) }
                }
            }
            .overlay {
                if model.records.checkIns.isEmpty && model.records.sessions.isEmpty {
                    ContentUnavailableView("Nothing here yet", systemImage: "clock")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
            .navigationTitle("History")
        }

        private func delete(_ ids: [UUID]) {
            Task { for id in ids { await model.deleteRecord(id) } }
        }
    }
#endif
