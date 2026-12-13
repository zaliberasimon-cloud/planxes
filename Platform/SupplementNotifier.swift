import Foundation
import SwiftData
import UserNotifications

/// Plant die Supplement-Erinnerungen (lokal) und verarbeitet „Genommen“ direkt aus der Mitteilung.
enum SupplementNotifier {
    static let category = "px.supp"
    static let takenAction = "px.supp.taken"
    private static let prefix = "px.supp."

    static func registerCategories() {
        let taken = UNNotificationAction(identifier: takenAction, title: "Genommen ✓", options: [])
        let supplements = UNNotificationCategory(identifier: category, actions: [taken], intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([supplements])
    }

    /// Ersetzt alle Supplement-Erinnerungen durch den aktuellen Stand. Gibt `false` zurück, wenn Mitteilungen verboten sind.
    @discardableResult
    static func reschedule(_ entries: [SupplementPlanEntry]) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        guard !entries.isEmpty else { return true }
        // UI-Tests: kein System-Dialog, der die Bedienung blockiert
        if ProcessInfo.processInfo.arguments.contains("-uiDemo") { return true }
        guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return false }

        for slot in SupplementSchedule.slots(for: entries) {
            var components = DateComponents()
            components.hour = slot.minutes / 60
            components.minute = slot.minutes % 60
            if let weekday = slot.weekday { components.weekday = weekday == 7 ? 1 : weekday + 1 }
            let content = UNMutableNotificationContent()
            content.title = "Supplements · \(SupplementSchedule.timeLabel(slot.minutes))"
            content.body = slot.names.joined(separator: ", ")
            content.sound = .default
            content.categoryIdentifier = category
            content.interruptionLevel = .active
            content.userInfo = ["ids": slot.ids.map(\.uuidString), "minutes": slot.minutes]
            let id = "\(prefix)\(slot.minutes).\(slot.weekday ?? 0)"
            try? await center.add(UNNotificationRequest(identifier: id, content: content,
                                                        trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)))
        }
        return true
    }

    @MainActor
    static func rescheduleAll(_ context: ModelContext) async -> Bool {
        let all = (try? context.fetch(FetchDescriptor<Supplement>())) ?? []
        let entries = all.filter { $0.isActive && $0.remindersOn && !$0.times.isEmpty && !$0.weekdays.isEmpty }
            .map { SupplementPlanEntry(id: $0.id, name: $0.name, times: $0.times, weekdays: $0.weekdays) }
        return await reschedule(entries)
    }

    /// Einnahme protokollieren (aus der App oder aus der Mitteilung). Doppelte Einträge je Tag/Uhrzeit werden vermieden.
    @MainActor
    static func markTaken(ids: [UUID], slot: Int, at date: Date = .now, context: ModelContext) {
        let start = Calendar.current.startOfDay(for: date)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? date
        let existing = (try? context.fetch(FetchDescriptor<SupplementIntake>(predicate: #Predicate<SupplementIntake> { $0.date >= start && $0.date < end }))) ?? []
        let supplements = (try? context.fetch(FetchDescriptor<Supplement>())) ?? []
        for id in ids where !existing.contains(where: { $0.supplementID == id && $0.slot == slot }) {
            let name = supplements.first { $0.id == id }?.name ?? "Supplement"
            context.insert(SupplementIntake(date: date, supplementID: id, name: name, slot: slot))
        }
        try? context.save()
    }
}
