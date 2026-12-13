import ActivityKit
import Foundation
import Observation
import UIKit
import UserNotifications

/// Steuert den Pausentimer: Anzeige in der App, Live Activity/Dynamic Island und Signal am Ende.
@MainActor
@Observable
final class RestTimerController {
    static let shared = RestTimerController()

    private(set) var timer: RestTimer?
    private(set) var exerciseID: String = ""
    private(set) var exerciseName: String = ""
    private(set) var setLabel: String = ""
    var isExpanded = false

    @ObservationIgnored private var finishTask: Task<Void, Never>?
    private let notificationID = "px.rest"

    var isRunning: Bool { timer != nil }

    func start(seconds: Int, exerciseID: String, exerciseName: String, setLabel: String) async {
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.setLabel = setLabel
        timer = RestTimer(start: .now, seconds: TimeInterval(seconds))
        await publish(newActivity: true)
    }

    func adjust(by seconds: Int) async {
        guard var current = timer else { return }
        current.adjust(by: TimeInterval(seconds), now: .now)
        timer = current
        if current.isFinished(at: .now) { await finish(signal: false); return }
        await publish(newActivity: false)
    }

    func setDuration(_ seconds: Int) async {
        guard var current = timer else { return }
        current.setDuration(TimeInterval(seconds), now: .now)
        timer = current
        if current.isFinished(at: .now) { await finish(signal: false); return }
        await publish(newActivity: false)
    }

    func skip() async { await finish(signal: false) }

    // MARK: intern

    private func publish(newActivity: Bool) async {
        guard let timer else { return }
        scheduleNotification(at: timer.end)
        scheduleFinish(at: timer.end)
        let state = RestTimerAttributes.ContentState(startDate: timer.start, endDate: timer.end,
                                                     exerciseName: exerciseName, setLabel: setLabel)
        let content = ActivityContent(state: state, staleDate: timer.end.addingTimeInterval(60))
        let existing = Activity<RestTimerAttributes>.activities
        if !newActivity, let activity = existing.first {
            await activity.update(content)
            return
        }
        for activity in existing { await activity.end(nil, dismissalPolicy: .immediate) }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        _ = try? Activity.request(attributes: RestTimerAttributes(workoutName: "Planxes"), content: content)
    }

    private func scheduleFinish(at end: Date) {
        finishTask?.cancel()
        finishTask = Task { [weak self] in
            let delay = end.timeIntervalSinceNow
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            guard !Task.isCancelled else { return }
            await self?.finish(signal: true)
        }
    }

    private func finish(signal: Bool) async {
        finishTask?.cancel()
        finishTask = nil
        timer = nil
        isExpanded = false
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [notificationID])
        for activity in Activity<RestTimerAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        if signal { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }

    private func scheduleNotification(at end: Date) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        let content = UNMutableNotificationContent()
        content.title = "Pause vorbei"
        content.body = "Nächster Satz: \(exerciseName)"
        content.sound = .default
        content.interruptionLevel = .active
        let interval = max(1, end.timeIntervalSinceNow)
        let request = UNNotificationRequest(identifier: notificationID, content: content,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false))
        Task {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
            try? await center.add(request)
        }
    }
}
