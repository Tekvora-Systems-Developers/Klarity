import Foundation
import UserNotifications

enum NotificationHelper {
    static func scheduleReminder(for task: TaskItem) {
        // UNUserNotificationCenter requires a bundled app with CFBundleIdentifier; guard gracefully
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])

        guard let reminder = task.reminderTime, !task.isCompleted else { return }

        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = task.title.isEmpty ? "Klarity Reminder" : task.title
            if !task.notes.isEmpty {
                content.body = task.notes
            }
            content.sound = .default

            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: task.id.uuidString, content: content, trigger: trigger)
            center.add(request)
        }
    }

    static func cancelReminder(for taskId: UUID) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [taskId.uuidString])
    }
}
