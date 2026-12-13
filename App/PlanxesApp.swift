import SwiftData
import SwiftUI
import UserNotifications

@main
struct PlanxesApp: App {
    private let container: ModelContainer
    @State private var router = AppRouter()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        let demo = ProcessInfo.processInfo.arguments.contains("-uiDemo")
        do {
            container = try PlanxesStore.makeContainer(inMemory: demo)
        } catch {
            fatalError("Datenspeicher konnte nicht geöffnet werden: \(error)")
        }
        if demo {
            MainActor.assumeIsolated { DemoData.seed(container.mainContext) }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .preferredColorScheme(.dark)
                .tint(PX.green)
        }
        .modelContainer(container)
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
