import SwiftData
import SwiftUI
import UserNotifications

@main
struct PlanxesApp: App {
    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            SpikeView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: LaunchRecord.self)
    }
}

/// Zeigt Mitteilungen auch dann an, wenn die App gerade im Vordergrund ist.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}

/// Durchstich: Jeder App-Start wird gespeichert, um Datenerhalt nach Neuinstallation zu prüfen.
@Model
final class LaunchRecord {
    var date: Date
    var appVersion: String

    init(date: Date, appVersion: String) {
        self.date = date
        self.appVersion = appVersion
    }
}
