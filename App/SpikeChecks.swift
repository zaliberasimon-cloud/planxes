import ActivityKit
import Foundation
import HealthKit
import Observation
import UIKit
import UserNotifications

enum CheckState: Equatable {
    case idle
    case running
    case ok(String)
    case failed(String)
}

/// Technischer Durchstich: prüft jede Plattformfunktion, die Planxes braucht, unter Gratis-Signatur + Sideloadly.
@MainActor
@Observable
final class SpikeChecks {
    static let shared = SpikeChecks()
    static var appGroupID: String { AppGroup.identifier }

    var liveActivity: CheckState = .idle
    var notification: CheckState = .idle
    var health: CheckState = .idle
    var appGroup: CheckState = .idle
    var backup: CheckState = .idle
    var haptics: CheckState = .idle
    var intent: CheckState = .idle

    private let healthStore = HKHealthStore()
    private let bookmarkKey = "px.backupFolderBookmark"

    // MARK: Pausentimer (Live Activity + Signal)

    func startRestTimer(seconds: TimeInterval = 90, source: String = "App") async {
        liveActivity = .running
        let start = Date.now
        let end = start.addingTimeInterval(seconds)

        let signalScheduled = await schedule(
            id: "px.rest",
            after: seconds,
            title: "Pause vorbei",
            body: "Nächster Satz: Tuck Planche Hold"
        )

        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            liveActivity = .failed("Live Activities sind für Planxes in den Einstellungen deaktiviert.")
            return
        }

        await endRestTimer()
        let state = RestTimerAttributes.ContentState(
            startDate: start,
            endDate: end,
            exerciseName: "Tuck Planche Hold",
            setLabel: "Satz 2 von 4"
        )
        do {
            _ = try Activity.request(
                attributes: RestTimerAttributes(workoutName: "Durchstich"),
                content: .init(state: state, staleDate: end.addingTimeInterval(120))
            )
            let time = end.formatted(date: .omitted, time: .standard)
            let signal = signalScheduled ? "Signal geplant." : "Signal NICHT geplant."
            liveActivity = .ok("Läuft bis \(time), gestartet über \(source). \(signal) Sperrbildschirm und Dynamic Island prüfen.")
        } catch {
            liveActivity = .failed(error.localizedDescription)
        }
    }

    func endRestTimer() async {
        for activity in Activity<RestTimerAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["px.rest"])
    }

    // MARK: Mitteilungen

    func testNotification() async {
        notification = .running
        if await schedule(
            id: "px.test",
            after: 10,
            title: "Planxes-Test",
            body: "Signal nach 10 Sekunden angekommen."
        ) {
            notification = .ok("Kommt in 10 s. App in den Hintergrund legen oder Bildschirm sperren.")
        }
    }

    private func schedule(id: String, after seconds: TimeInterval, title: String, body: String) async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            guard try await center.requestAuthorization(options: [.alert, .sound, .badge]) else {
                notification = .failed("Mitteilungen sind nicht erlaubt.")
                return false
            }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            content.interruptionLevel = .active
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            return true
        } catch {
            notification = .failed(error.localizedDescription)
            return false
        }
    }

    // MARK: Apple Health

    func testHealth() async {
        health = .running
        guard HKHealthStore.isHealthDataAvailable() else {
            health = .failed("HealthKit ist auf diesem Gerät nicht verfügbar.")
            return
        }
        let protein = HKQuantityType(.dietaryProtein)
        do {
            try await healthStore.requestAuthorization(
                toShare: [protein, HKObjectType.workoutType()],
                read: [HKQuantityType(.bodyMass)]
            )
            let sample = HKQuantitySample(
                type: protein,
                quantity: HKQuantity(unit: .gram(), doubleValue: 1),
                start: .now,
                end: .now
            )
            try await healthStore.save(sample)
            try await healthStore.delete(sample)
            health = .ok("Berechtigung, Schreiben und Löschen funktionieren.")
        } catch {
            health = .failed(error.localizedDescription)
        }
    }

    // MARK: App Group

    func testAppGroup() {
        guard let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) else {
            appGroup = .failed("Kein App-Group-Container: Berechtigung fehlt oder wurde beim Signieren entfernt.")
            return
        }
        let file = url.appending(path: "px-test.txt")
        let stamp = Date.now.ISO8601Format()
        do {
            try stamp.write(to: file, atomically: true, encoding: .utf8)
            let back = try String(contentsOf: file, encoding: .utf8)
            appGroup = back == stamp ? .ok("Schreiben und Lesen funktionieren.") : .failed("Gelesener Wert weicht ab.")
        } catch {
            appGroup = .failed(error.localizedDescription)
        }
    }

    // MARK: Backup-Ordner (z. B. iCloud Drive)

    var hasBackupFolder: Bool { UserDefaults.standard.data(forKey: bookmarkKey) != nil }

    func chooseBackupFolder(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else {
            backup = .failed("Kein Zugriff auf den gewählten Ordner.")
            return
        }
        defer { url.stopAccessingSecurityScopedResource() }
        do {
            let bookmark = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
            try writeBackupTest(into: url)
        } catch {
            backup = .failed(error.localizedDescription)
        }
    }

    /// Schreibt erneut über das gespeicherte Lesezeichen – beweist dauerhaften Zugriff über App-Neustarts hinweg.
    func writeBackupAgain() {
        guard let bookmark = UserDefaults.standard.data(forKey: bookmarkKey) else {
            backup = .failed("Noch kein Ordner gewählt.")
            return
        }
        do {
            var stale = false
            let url = try URL(resolvingBookmarkData: bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
            guard url.startAccessingSecurityScopedResource() else {
                backup = .failed("Zugriff auf den gespeicherten Ordner verweigert.")
                return
            }
            defer { url.stopAccessingSecurityScopedResource() }
            if stale {
                let fresh = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
                UserDefaults.standard.set(fresh, forKey: bookmarkKey)
            }
            try writeBackupTest(into: url)
        } catch {
            backup = .failed(error.localizedDescription)
        }
    }

    private func writeBackupTest(into folder: URL) throws {
        let file = folder.appending(path: "planxes-backup-test.json")
        let json = #"{"app":"Planxes","test":true,"date":"\#(Date.now.ISO8601Format())"}"#
        var coordinationError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &coordinationError) { target in
            do { try Data(json.utf8).write(to: target, options: .atomic) } catch { writeError = error }
        }
        if let error = coordinationError ?? writeError { throw error }
        backup = .ok("Geschrieben: \(folder.lastPathComponent)/planxes-backup-test.json")
    }

    // MARK: Vibration

    func testHaptics() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        haptics = .ok("Vibration ausgelöst. Gespürt?")
    }

    // MARK: Erweiterung

    var bundledExtensions: [String] {
        guard
            let url = Bundle.main.builtInPlugInsURL,
            let items = try? FileManager.default.contentsOfDirectory(atPath: url.path)
        else { return [] }
        return items.filter { $0.hasSuffix(".appex") }.sorted()
    }
}
