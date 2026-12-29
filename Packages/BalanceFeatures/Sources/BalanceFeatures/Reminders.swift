import Foundation

/// Choices about reminders. They contain no health data.
public struct ReminderPreferences: Codable, Equatable, Sendable {
    public var weeklySummary: Bool
    public var breathing: Bool
    /// Minutes after midnight, local time.
    public var breathingMinute: Int

    /// Everything is off until the person turns it on.
    public init(weeklySummary: Bool = false, breathing: Bool = false, breathingMinute: Int = 21 * 60) {
        self.weeklySummary = weeklySummary
        self.breathing = breathing
        self.breathingMinute = breathingMinute
    }

    /// At most one breathing reminder a day and one summary a week. Neither reacts to a
    /// measurement, because single readings outside the usual range are normal.
    public var reminders: [Reminder] {
        var reminders: [Reminder] = []
        if weeklySummary {
            reminders.append(
                Reminder(
                    id: "weekly-summary", weekday: 1, hour: 10, minute: 0, title: "Your week in Balance",
                    body: "Your weekly summary is ready."))
        }
        if breathing {
            reminders.append(
                Reminder(
                    id: "breathing", weekday: nil, hour: breathingMinute / 60, minute: breathingMinute % 60,
                    title: "Time to breathe", body: "Take a moment, if you like."))
        }
        return reminders
    }
}

public struct Reminder: Identifiable, Equatable, Sendable {
    public static let allIDs = ["weekly-summary", "breathing"]

    public let id: String
    /// 1 is Sunday, as in `DateComponents`. `nil` repeats every day.
    public let weekday: Int?
    public let hour: Int
    public let minute: Int
    public let title: String
    public let body: String
}

/// Asks for permission if needed and replaces all scheduled reminders.
public protocol ReminderScheduling: Sendable {
    /// Returns `false` when the person does not allow notifications.
    func schedule(_ reminders: [Reminder]) async -> Bool
}
