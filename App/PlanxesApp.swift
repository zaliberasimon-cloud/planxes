import SwiftData
import SwiftUI
import UserNotifications

@main
struct PlanxesApp: App {
    private let container: ModelContainer
    @State private var router = AppRouter()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared
        SupplementNotifier.registerCategories()
        let demo = ProcessInfo.processInfo.arguments.contains("-uiDemo")
        do {
            container = try PlanxesStore.makeContainer(inMemory: demo)
        } catch {
            fatalError("Datenspeicher konnte nicht geöffnet werden: \(error)")
        }
        let container = container
        MainActor.assumeIsolated {
            PlanxesStore.shared = container
            if demo { DemoData.seed(container.mainContext) }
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

/// Zeigt Mitteilungen auch im Vordergrund und verarbeitet „Genommen“ bei Supplements.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == SupplementNotifier.takenAction else { return }
        let info = response.notification.request.content.userInfo
        let ids = (info["ids"] as? [String] ?? []).compactMap(UUID.init(uuidString:))
        let slot = info["minutes"] as? Int ?? 0
        await MainActor.run {
            guard let container = PlanxesStore.shared else { return }
            SupplementNotifier.markTaken(ids: ids, slot: slot, context: container.mainContext)
        }
    }
}
