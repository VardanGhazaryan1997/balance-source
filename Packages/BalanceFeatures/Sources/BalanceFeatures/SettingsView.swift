#if os(iOS)
    import BalanceDesignSystem
    import BalanceDomain
    import SwiftUI

    struct SettingsView: View {
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.openURL) private var openURL
        @State private var confirmsDeletion = false
        let model: AppModel

        var body: some View {
            NavigationStack {
                Form {
                    reminders
                    Section("Your data") {
                        NavigationLink("Health access") {
                            InformationView(title: "Health access", paragraphs: Information.access)
                        }
                        NavigationLink("Privacy") {
                            InformationView(title: "Privacy", paragraphs: Information.privacy)
                        }
                        Button("Delete Balance Data", role: .destructive) { confirmsDeletion = true }
                            .accessibilityIdentifier("delete-data")
                    }
                    Section("About") {
                        NavigationLink("How Balance works") {
                            InformationView(title: "How Balance works", paragraphs: Information.method)
                        }
                        LabeledContent("Data", value: model.usesSampleData ? "Simulated" : "Apple Health")
                        LabeledContent("Version", value: version)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
                .navigationTitle("Settings")
                .confirmationDialog(
                    "Delete all Balance data?", isPresented: $confirmsDeletion, titleVisibility: .visible
                ) {
                    Button("Delete", role: .destructive) { Task { await model.deleteAllData() } }
                } message: {
                    Text(
                        "This removes your check-ins and breathing sessions from iPhone and Apple Watch. Data in the Health app stays."
                    )
                }
            }
        }

        private var reminders: some View {
            Section {
                Toggle("Weekly summary", isOn: binding(\.weeklySummary))
                Toggle("Breathing reminder", isOn: binding(\.breathing))
                if model.reminders.breathing {
                    DatePicker("Time", selection: breathingTime, displayedComponents: .hourAndMinute)
                }
                if model.remindersBlocked {
                    Button("Allow notifications in Settings") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                    }
                }
            } header: {
                Text("Reminders")
            } footer: {
                Text("Balance never sends alerts about single measurements.")
            }
        }

        private func binding(_ keyPath: WritableKeyPath<ReminderPreferences, Bool> & Sendable) -> Binding<Bool> {
            Binding {
                model.reminders[keyPath: keyPath]
            } set: { value in
                var preferences = model.reminders
                preferences[keyPath: keyPath] = value
                Task { [preferences] in await model.setReminders(preferences) }
            }
        }

        private var breathingTime: Binding<Date> {
            Binding {
                let minute = model.reminders.breathingMinute
                return Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date())
                    ?? Date()
            } set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                var preferences = model.reminders
                preferences.breathingMinute = (parts.hour ?? 21) * 60 + (parts.minute ?? 0)
                Task { [preferences] in await model.setReminders(preferences) }
            }
        }

        private var version: String {
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
        }
    }

    private struct InformationView: View {
        @Environment(\.colorScheme) private var colorScheme
        let title: String
        let paragraphs: [String]

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(paragraphs, id: \.self) { Text($0) }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Aurora.gradient(for: colorScheme), ignoresSafeAreaEdges: .all)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
#endif
