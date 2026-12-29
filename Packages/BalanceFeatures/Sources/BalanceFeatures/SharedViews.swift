#if os(iOS) || os(watchOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    extension Feeling {
        var title: String {
            switch self {
            case .veryLow: "Very low"
            case .low: "Low"
            case .neutral: "Okay"
            case .good: "Good"
            case .veryGood: "Very good"
            }
        }

        /// Fills up with the feeling, so it reads without color.
        var symbol: String {
            switch self {
            case .veryLow: "circle"
            case .low: "circle.bottomhalf.filled"
            case .neutral: "circle.lefthalf.filled"
            case .good: "circle.inset.filled"
            case .veryGood: "circle.fill"
            }
        }
    }

    /// A row background has to be a view, and `Surface` is only a style.
    struct CardBackground: View {
        var body: some View { Rectangle().fill(Surface.card) }
    }

    /// One tap records how the person feels.
    struct CheckInView: View {
        @Environment(\.dismiss) private var dismiss
        @State private var chosen: Feeling?
        let model: AppModel

        var body: some View {
            List {
                Section {
                    ForEach(Feeling.allCases.reversed(), id: \.self) { feeling in
                        Button {
                            guard chosen == nil else { return }
                            chosen = feeling
                            Task {
                                await model.checkIn(feeling)
                                dismiss()
                            }
                        } label: {
                            Label(feeling.title, systemImage: feeling.symbol)
                        }
                        .accessibilityIdentifier("feeling-\(feeling.rawValue)")
                    }
                } footer: {
                    Text("Only you decide what this means. Balance never guesses how you feel.")
                }
            }
            .navigationTitle("How do you feel?")
            .sensoryFeedback(.success, trigger: chosen)
        }
    }

    /// Choose a length, then follow the circle.
    struct BreathingView: View {
        @AppStorage("breathingMinutes") private var minutes = 2
        @State private var start: Date?
        let model: AppModel

        var body: some View {
            Group {
                if let start {
                    BreathingSessionView(start: start, length: TimeInterval(minutes * 60)) { duration in
                        self.start = nil
                        Task { await model.finishBreathing(startedAt: start, duration: duration) }
                    }
                } else {
                    setup
                }
            }
            .navigationTitle("Breathe")
        }

        private var setup: some View {
            VStack(spacing: 20) {
                Picker("Length", selection: $minutes) {
                    ForEach([1, 2, 3, 5], id: \.self) { Text("\($0) min").tag($0) }
                }
                #if os(iOS)
                    .pickerStyle(.segmented)
                #else
                    .pickerStyle(.wheel)
                #endif
                Button {
                    start = Date()
                } label: {
                    Text("Start").foregroundStyle(Surface.onTone).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("start-breathing")
                #if os(iOS)
                    Text("Breathe at a slow, comfortable pace. Stop if you feel dizzy or unwell.")
                        .font(.footnote)
                        .foregroundStyle(Surface.secondaryText)
                        .multilineTextAlignment(.center)
                #endif
            }
            .padding()
        }
    }

    private struct BreathingSessionView: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase
        @State private var phase = BreathingPattern.Phase.inhale
        let start: Date
        let length: TimeInterval
        let onFinish: (TimeInterval) -> Void

        private let pattern = BreathingPattern()

        var body: some View {
            VStack(spacing: 16) {
                TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                    let elapsed = context.date.timeIntervalSince(start)
                    circle(fullness: pattern.fullness(at: elapsed))
                        .onChange(of: pattern.phase(at: elapsed)) { _, new in phase = new }
                }
                Text(phase == .inhale ? "Breathe in" : "Breathe out")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .contentTransition(.opacity)
                Button("End") { finish() }
                    .accessibilityIdentifier("end-breathing")
            }
            .padding()
            .sensoryFeedback(trigger: phase) { _, new in
                new == .inhale ? .impact(weight: .medium) : .impact(weight: .light)
            }
            .task {
                try? await Task.sleep(for: .seconds(max(0, length - Date().timeIntervalSince(start))))
                if !Task.isCancelled { finish() }
            }
            // The guide stops in the background, so that time must not count as breathing.
            .onChange(of: scenePhase) { _, new in
                if new == .background { finish() }
            }
            #if os(iOS)
                .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
                .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            #endif
        }

        /// With Reduce Motion on, the circle keeps its size and changes brightness instead.
        private func circle(fullness: Double) -> some View {
            Circle()
                .fill(Tone.calm.opacity(0.25 + 0.5 * fullness))
                .overlay { Circle().strokeBorder(Tone.calm, lineWidth: 2) }
                .scaleEffect(reduceMotion ? 0.8 : 0.45 + 0.55 * fullness)
                .frame(maxWidth: 260, maxHeight: 260)
                .accessibilityHidden(true)
        }

        private func finish() {
            onFinish(min(length, Date().timeIntervalSince(start)))
        }
    }

    /// Explains what Balance reads before the system asks for permission.
    struct PermissionView: View {
        @State private var isAsking = false
        let model: AppModel

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Know your usual")
                        .font(.system(.title, design: .rounded, weight: .bold))
                    Text(
                        "Balance compares your heart rate variability, resting heart rate, breathing rate and "
                            + "sleep with your own recent days.")
                    Label("Everything stays on your devices.", systemImage: "lock")
                    Label("Balance only reads. It never changes your health data.", systemImage: "eye")
                    Label("You can choose what to share, and change it later.", systemImage: "hand.raised")
                    Button {
                        isAsking = true
                        Task {
                            await model.requestAccess()
                            isAsking = false
                        }
                    } label: {
                        Text("Continue").foregroundStyle(Surface.onTone).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(isAsking)
                    Text("Balance is not a medical device. It does not diagnose or treat any condition.")
                        .font(.footnote)
                        .foregroundStyle(Surface.secondaryText)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
#endif
