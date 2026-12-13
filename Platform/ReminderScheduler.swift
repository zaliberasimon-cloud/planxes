import Foundation
import UserNotifications

/// Tägliche Trainingserinnerung an Trainingstagen (lokal, ohne Server).
enum ReminderScheduler {
    static let enabledKey = "px.reminder.enabled"
    static let minutesKey = "px.reminder.minutes"
    private static let prefix = "px.reminder."

    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }
    static var minutesOfDay: Int {
        let stored = UserDefaults.standard.object(forKey: minutesKey) as? Int
        return stored ?? 17 * 60
    }

    /// Plant für jeden Trainingstag eine wöchentlich wiederkehrende Mitteilung.
    static func apply(enabled: Bool, minutesOfDay: Int, days: [(weekday: Int, title: String)]) async -> Bool {
        UserDefaults.standard.set(enabled, forKey: enabledKey)
        UserDefaults.standard.set(minutesOfDay, forKey: minutesKey)
        let center = UNUserNotificationCenter.current()
        let ids = (1...7).map { "\(prefix)\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard enabled else { return true }
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return false }
        for day in days {
            var components = DateComponents()
            // ISO 1 = Montag → Calendar 2 = Montag, ISO 7 = Sonntag → 1
            components.weekday = day.weekday == 7 ? 1 : day.weekday + 1
            components.hour = minutesOfDay / 60
            components.minute = minutesOfDay % 60
            let content = UNMutableNotificationContent()
            content.title = "Heute: \(day.title)"
            content.body = "Dein Training wartet."
            content.sound = .default
            let request = UNNotificationRequest(identifier: "\(prefix)\(day.weekday)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true))
            try? await center.add(request)
        }
        return true
    }
}
