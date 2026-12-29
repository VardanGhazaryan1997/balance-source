#if canImport(UserNotifications)
    import Foundation
    import UserNotifications

    public struct NotificationReminderScheduler: ReminderScheduling {
        public init() {}

        public func schedule(_ reminders: [Reminder]) async -> Bool {
            let center = UNUserNotificationCenter.current()
            // Adding a request replaces the one with the same ID, so only unwanted ones are removed.
            let wanted = Set(reminders.map(\.id))
            center.removePendingNotificationRequests(
                withIdentifiers: Reminder.allIDs.filter { !wanted.contains($0) })
            guard !reminders.isEmpty else { return true }
            guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else {
                return false
            }
            for reminder in reminders {
                let content = UNMutableNotificationContent()
                content.title = reminder.title
                content.body = reminder.body
                let time = DateComponents(
                    hour: reminder.hour, minute: reminder.minute, weekday: reminder.weekday)
                let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
                do {
                    try await center.add(
                        UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
                } catch {
                    return false
                }
            }
            return true
        }
    }
#endif
